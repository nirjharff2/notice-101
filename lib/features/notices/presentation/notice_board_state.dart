import '../domain/notice.dart';

enum NoticeLoadStatus { loading, ready, error }

/// A retry captures its original operation, even if the selection changes.
class ReadFailure {
  const ReadFailure({
    required this.noticeId,
    required this.messageKey,
    required this.revision,
  });

  final String? noticeId;
  final String messageKey;
  final int revision;
}

/// Immutable presentation state; notice content itself is a Freezed model.
class NoticeBoardState {
  NoticeBoardState({
    this.status = NoticeLoadStatus.loading,
    List<Notice> notices = const [],
    Set<String> pendingIds = const {},
    this.expandedId,
    this.unreadOnly = false,
    this.category,
    this.refreshing = false,
    this.bulkPending = false,
    this.failureRevision = 0,
    this.failure,
  }) : notices = List.unmodifiable(notices),
       pendingIds = Set.unmodifiable(pendingIds);

  final NoticeLoadStatus status;
  final List<Notice> notices;
  final Set<String> pendingIds;
  final String? expandedId;
  final bool unreadOnly;
  final String? category;
  final bool refreshing;
  final bool bulkPending;
  final int failureRevision;
  final ReadFailure? failure;

  int get unreadCount => notices.where((notice) => !notice.isRead).length;

  bool get isBusy =>
      status == NoticeLoadStatus.loading ||
      refreshing ||
      bulkPending ||
      pendingIds.isNotEmpty;

  List<Notice> get visibleNotices => notices
      .where((notice) {
        final matchesCategory = category == null || notice.category == category;
        // Keep the body readable after optimistic read under the Unread filter.
        final matchesRead =
            !unreadOnly || !notice.isRead || notice.id == expandedId;
        return matchesCategory && matchesRead;
      })
      .toList(growable: false);

  static const _unchanged = Object();

  NoticeBoardState copyWith({
    NoticeLoadStatus? status,
    List<Notice>? notices,
    Set<String>? pendingIds,
    Object? expandedId = _unchanged,
    bool? unreadOnly,
    Object? category = _unchanged,
    bool? refreshing,
    bool? bulkPending,
    int? failureRevision,
    Object? failure = _unchanged,
  }) => NoticeBoardState(
    status: status ?? this.status,
    notices: notices ?? this.notices,
    pendingIds: pendingIds ?? this.pendingIds,
    expandedId: identical(expandedId, _unchanged)
        ? this.expandedId
        : expandedId as String?,
    unreadOnly: unreadOnly ?? this.unreadOnly,
    category: identical(category, _unchanged)
        ? this.category
        : category as String?,
    refreshing: refreshing ?? this.refreshing,
    bulkPending: bulkPending ?? this.bulkPending,
    failureRevision: failureRevision ?? this.failureRevision,
    failure: identical(failure, _unchanged)
        ? this.failure
        : failure as ReadFailure?,
  );
}
