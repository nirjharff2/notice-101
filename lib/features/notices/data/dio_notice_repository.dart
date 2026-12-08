import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../domain/debug_options.dart';
import '../domain/notice.dart';
import '../domain/notice_repository.dart';
import 'mock_notice_api_adapter.dart';
import 'network_status.dart';
import 'read_state_store.dart';

class DioNoticeRepository implements NoticeRepository {
  DioNoticeRepository(this._dio);

  factory DioNoticeRepository.create({
    required DebugOptions debugOptions,
    required ReadStateStore store,
    NetworkStatus? networkStatus,
    String? seedJson,
    Duration loadDelay = const Duration(seconds: 5),
    Duration saveDelay = const Duration(milliseconds: 600),
  }) {
    final dio = Dio(
      BaseOptions(
        // Reserved domain, intercepted locally; no network request is sent.
        baseUrl: 'https://notice101.invalid',
        responseType: ResponseType.json,
      ),
    );
    dio.httpClientAdapter = MockNoticeApiAdapter(
      seedLoader: () async =>
          seedJson ?? await rootBundle.loadString('assets/data/notices.json'),
      store: store,
      debugOptions: debugOptions,
      networkStatus: networkStatus ?? ConnectivityNetworkStatus(),
      loadDelay: loadDelay,
      saveDelay: saveDelay,
    );
    return DioNoticeRepository(dio);
  }

  final Dio _dio;

  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/notices',
        queryParameters: {if (unreadOnly) 'filter': 'unread'},
      );
      final rows = response.data?['notices'];
      if (rows is! List<dynamic>) {
        throw const NoticeFailure(NoticeFailureKind.invalidData);
      }
      return List<Notice>.unmodifiable(
        rows.map((row) => Notice.fromJson(row as Map<String, dynamic>)),
      );
    } on DioException catch (error) {
      throw _failureFrom(error, NoticeFailureKind.load);
    } on NoticeFailure {
      rethrow;
    } on Object {
      throw const NoticeFailure(NoticeFailureKind.invalidData);
    }
  }

  @override
  Future<void> markRead(String id) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/notices/${Uri.encodeComponent(id)}/read',
      );
    } on DioException catch (error) {
      throw _failureFrom(error, NoticeFailureKind.save);
    }
  }

  @override
  Future<void> markAllRead() async {
    try {
      await _dio.post<Map<String, dynamic>>('/notices/read-all');
    } on DioException catch (error) {
      throw _failureFrom(error, NoticeFailureKind.save);
    }
  }

  NoticeFailure _failureFrom(DioException error, NoticeFailureKind fallback) {
    final cause = error.error;
    return cause is NoticeFailure ? cause : NoticeFailure(fallback);
  }

  void dispose() => _dio.close(force: true);
}
