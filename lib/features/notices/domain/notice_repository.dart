import 'notice.dart';

/// The application boundary used by presentation and controller code.
abstract interface class NoticeRepository {
  Future<List<Notice>> fetchNotices({bool unreadOnly = false});

  Future<void> markRead(String id);

  Future<void> markAllRead();
}

enum NoticeFailureKind { load, save, offline, storage, invalidData, notFound }

/// A safe, typed failure. The presentation layer supplies localized wording.
class NoticeFailure implements Exception {
  const NoticeFailure(this.kind);

  final NoticeFailureKind kind;

  @override
  String toString() => 'NoticeFailure(${kind.name})';
}
