import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/dependencies.dart';
import '../domain/notice.dart';
import 'notice_board_state.dart';

part 'notices_controller.g.dart';

@Riverpod(keepAlive: true)
class NoticesController extends _$NoticesController {
  final Set<Future<void>> _writes = {};
  Future<void>? _activeLoad;

  @override
  NoticeBoardState build() {
    // Start after the initial synchronous state is installed by Riverpod.
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(retryLoad());
    });
    return NoticeBoardState();
  }

  Future<void> retryLoad() => _load();

  Future<void> refresh() => _load();

  Future<void> _load() {
    // Multiple refresh/retry gestures share one operation and one five-second GET.
    if (_activeLoad case final active?) return active;
    final operation = _performLoad();
    _activeLoad = operation;
    unawaited(operation.then((_) => _activeLoad = null));
    return operation;
  }

  Future<void> _performLoad() async {
    state = state.copyWith(
      status: state.notices.isEmpty ? NoticeLoadStatus.loading : state.status,
      refreshing: state.notices.isNotEmpty,
      failure: null,
    );
    try {
      // Do not let a stale GET overwrite an optimistic mutation. While refreshing,
      // new mutations are disabled; existing mutations finish before this fetch.
      await Future.wait(_writes.toList(growable: false));
      if (!ref.mounted) return;
      final notices = await ref.read(noticeRepositoryProvider).fetchNotices();
      if (!ref.mounted) return;
      state = state.copyWith(
        notices: notices,
        status: NoticeLoadStatus.ready,
        refreshing: false,
        expandedId: notices.any((notice) => notice.id == state.expandedId)
            ? state.expandedId
            : null,
      );
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(status: NoticeLoadStatus.error, refreshing: false);
    }
  }

  void setUnreadOnly(bool value) {
    state = state.copyWith(unreadOnly: value, expandedId: null);
  }

  void setCategory(String? value) {
    state = state.copyWith(category: value, expandedId: null);
  }

  Future<void> toggleNotice(String id) async {
    if (state.status != NoticeLoadStatus.ready || state.refreshing) return;
    final notice = _find(id);
    if (notice == null || state.pendingIds.contains(id) || state.bulkPending) {
      return;
    }
    if (state.expandedId == id) {
      state = state.copyWith(expandedId: null);
      return;
    }
    state = state.copyWith(expandedId: id);
    if (!notice.isRead) await _markRead(id);
  }

  Future<void> _markRead(String id) {
    if (state.status != NoticeLoadStatus.ready ||
        state.refreshing ||
        state.bulkPending ||
        state.pendingIds.contains(id) ||
        _find(id)?.isRead != false) {
      return Future.value();
    }
    state = state.copyWith(
      notices: _withFlags({id}, isRead: true),
      pendingIds: {...state.pendingIds, id},
      failure: null,
    );
    return _track(_saveOne(id));
  }

  Future<void> _saveOne(String id) async {
    try {
      await ref.read(noticeRepositoryProvider).markRead(id);
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(notices: _withFlags({id}, isRead: false));
      _setFailure(id);
    } finally {
      if (ref.mounted) {
        state = state.copyWith(pendingIds: {...state.pendingIds}..remove(id));
      }
    }
  }

  Future<void> markAllRead() {
    if (state.status != NoticeLoadStatus.ready || state.isBusy) {
      return Future.value();
    }
    final ids = state.notices
        .where((notice) => !notice.isRead)
        .map((notice) => notice.id)
        .toSet();
    if (ids.isEmpty) return Future.value();
    state = state.copyWith(
      notices: _withFlags(ids, isRead: true),
      pendingIds: ids,
      bulkPending: true,
      expandedId: null,
      failure: null,
    );
    return _track(_saveAll(ids));
  }

  Future<void> _saveAll(Set<String> ids) async {
    try {
      await ref.read(noticeRepositoryProvider).markAllRead();
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(notices: _withFlags(ids, isRead: false));
      _setFailure(null);
    } finally {
      if (ref.mounted) {
        state = state.copyWith(pendingIds: {}, bulkPending: false);
      }
    }
  }

  Future<void> retrySave(ReadFailure failure) async {
    // A snackbar can outlive the operation that produced it. Queue its captured
    // retry behind a refresh or another write instead of silently dropping it.
    while (ref.mounted && (_activeLoad != null || _writes.isNotEmpty)) {
      final loading = _activeLoad;
      if (loading != null) await loading;
      await Future.wait(_writes.toList(growable: false));
    }
    if (!ref.mounted) return;
    if (state.status == NoticeLoadStatus.error) await retryLoad();
    if (!ref.mounted) return;
    if (failure.noticeId == null) {
      await markAllRead();
    } else {
      await _markRead(failure.noticeId!);
    }
  }

  Future<void> _track(Future<void> operation) {
    _writes.add(operation);
    unawaited(operation.then((_) => _writes.remove(operation)));
    return operation;
  }

  Notice? _find(String id) {
    for (final notice in state.notices) {
      if (notice.id == id) return notice;
    }
    return null;
  }

  List<Notice> _withFlags(Set<String> ids, {required bool isRead}) => state
      .notices
      .map(
        (notice) =>
            ids.contains(notice.id) ? notice.copyWith(isRead: isRead) : notice,
      )
      .toList(growable: false);

  void _setFailure(String? id) {
    final revision = state.failureRevision + 1;
    state = state.copyWith(
      failureRevision: revision,
      failure: ReadFailure(
        noticeId: id,
        messageKey: id == null ? 'bulk_save_error' : 'save_error',
        revision: revision,
      ),
    );
  }
}
