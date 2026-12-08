import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../domain/debug_options.dart';
import '../domain/notice.dart';
import '../domain/notice_repository.dart';
import 'network_status.dart';
import 'read_state_store.dart';

/// A deterministic, entirely local implementation of the brief's HTTP API.
///
/// All writes are queued. A write first persists its complete proposed snapshot
/// and only then updates API memory; a failed write cannot leak into a later GET.
class MockNoticeApiAdapter implements HttpClientAdapter {
  MockNoticeApiAdapter({
    required this.seedLoader,
    required this.store,
    required this.debugOptions,
    required this.networkStatus,
    this.loadDelay = const Duration(seconds: 5),
    this.saveDelay = const Duration(milliseconds: 600),
  });

  final Future<String> Function() seedLoader;
  final ReadStateStore store;
  final DebugOptions debugOptions;
  final NetworkStatus networkStatus;
  final Duration loadDelay;
  final Duration saveDelay;

  List<Notice>? _notices;
  Future<void>? _initializing;
  Future<void> _writeTail = Future<void>.value();
  bool _closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    final isLoad = options.method == 'GET' && path == '/notices';
    final isBulkWrite = options.method == 'POST' && path == '/notices/read-all';
    final singleMatch = RegExp(r'^/notices/([^/]+)/read$').firstMatch(path);
    final isSingleWrite = options.method == 'POST' && singleMatch != null;

    if (isLoad) {
      // Consume at request start, so rapid requests do not share a failure flag.
      final shouldFail = debugOptions.consumeFailLoad();
      final returnEmpty = debugOptions.emptyResponse;
      await Future<void>.delayed(loadDelay);
      await _checkAvailability();
      if (shouldFail) throw const NoticeFailure(NoticeFailureKind.load);
      // A fetch sees all writes accepted before its read boundary.
      await _writeTail;
      await _ensureInitialized();
      final unreadOnly = options.queryParameters['filter'] == 'unread';
      final notices = returnEmpty
          ? <Notice>[]
          : _notices!
                .where((notice) => !unreadOnly || !notice.isRead)
                .toList(growable: false);
      return _response({
        'server_time': DateTime.now().toUtc().toIso8601String(),
        'notices': notices.map((notice) => notice.toJson()).toList(),
      });
    }

    if (isBulkWrite || isSingleWrite) {
      final shouldFail = debugOptions.consumeFailSave();
      return _serializeWrite(() async {
        await Future<void>.delayed(saveDelay);
        await _checkAvailability();
        if (shouldFail) throw const NoticeFailure(NoticeFailureKind.save);
        await _ensureInitialized();

        final current = _notices!;
        if (isBulkWrite) {
          final updated = current.where((notice) => !notice.isRead).length;
          if (updated > 0) {
            await _commit(
              current.map((notice) => notice.copyWith(isRead: true)).toList(),
            );
          }
          return _response({'updated': updated});
        }

        final id = Uri.decodeComponent(singleMatch!.group(1)!);
        final index = current.indexWhere((notice) => notice.id == id);
        if (index < 0) throw const NoticeFailure(NoticeFailureKind.notFound);
        if (!current[index].isRead) {
          final proposed = List<Notice>.of(current);
          proposed[index] = current[index].copyWith(isRead: true);
          await _commit(proposed);
        }
        return _response({'id': id, 'is_read': true});
      });
    }

    return _response({'code': 'not_found'}, statusCode: 404);
  }

  Future<void> _checkAvailability() async {
    if (_closed) throw const NoticeFailure(NoticeFailureKind.load);
    if (debugOptions.simulateOffline || !await networkStatus.isOnline) {
      throw const NoticeFailure(NoticeFailureKind.offline);
    }
  }

  Future<void> _ensureInitialized() async {
    if (_notices != null) return;
    final existing = _initializing;
    if (existing != null) {
      await existing;
      return;
    }
    final operation = _loadSeed();
    _initializing = operation;
    try {
      await operation;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _loadSeed() async {
    late final List<Notice> seed;
    try {
      final decoded = jsonDecode(await seedLoader()) as Map<String, dynamic>;
      final rows = decoded['notices'] as List<dynamic>;
      seed = rows
          .map((row) => Notice.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
      final ids = seed.map((notice) => notice.id).toSet();
      if (ids.length != seed.length ||
          seed.any(
            (notice) =>
                notice.id.isEmpty ||
                !const {
                  'classes',
                  'exams',
                  'general',
                }.contains(notice.category) ||
                notice.titleEn.isEmpty ||
                notice.titleBn.isEmpty ||
                notice.bodyEn.isEmpty ||
                notice.bodyBn.isEmpty ||
                !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d$')
                    .hasMatch(notice.publishedAt),
          )) {
        throw const NoticeFailure(NoticeFailureKind.invalidData);
      }
    } on Object {
      throw const NoticeFailure(NoticeFailureKind.invalidData);
    }

    final persisted = await store.read();
    _notices = seed
        .map(
          (notice) =>
              notice.copyWith(isRead: persisted[notice.id] ?? notice.isRead),
        )
        .toList(growable: false);
  }

  Future<void> _commit(List<Notice> proposed) async {
    final flags = {for (final notice in proposed) notice.id: notice.isRead};
    try {
      await store.write(flags);
    } on Object {
      throw const NoticeFailure(NoticeFailureKind.storage);
    }
    _notices = proposed;
  }

  Future<ResponseBody> _serializeWrite(Future<ResponseBody> Function() action) {
    final operation = _writeTail.then((_) => action());
    // A failed request must not poison the queue for the next request.
    _writeTail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return operation;
  }

  ResponseBody _response(Map<String, dynamic> body, {int statusCode = 200}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        statusCode,
        headers: {
          Headers.contentTypeHeader: ['application/json; charset=utf-8'],
        },
      );

  @override
  void close({bool force = false}) {
    _closed = true;
  }
}
