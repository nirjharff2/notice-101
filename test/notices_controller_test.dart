import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/app/dependencies.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notice_repository.dart';
import 'package:notice_101/features/notices/presentation/notice_board_state.dart';
import 'package:notice_101/features/notices/presentation/notices_controller.dart';

const fixture = [
  Notice(
    id: 'a',
    category: 'classes',
    titleEn: 'Class',
    titleBn: 'ক্লাস',
    bodyEn: 'Class details',
    bodyBn: 'ক্লাসের বিবরণ',
    publishedAt: '09:00:00',
    isRead: false,
  ),
  Notice(
    id: 'b',
    category: 'exams',
    titleEn: 'Exam',
    titleBn: 'পরীক্ষা',
    bodyEn: 'Exam details',
    bodyBn: 'পরীক্ষার বিবরণ',
    publishedAt: '10:00:00',
    isRead: false,
  ),
  Notice(
    id: 'c',
    category: 'general',
    titleEn: 'Holiday',
    titleBn: 'ছুটি',
    bodyEn: 'Holiday details',
    bodyBn: 'ছুটির বিবরণ',
    publishedAt: '11:00:00',
    isRead: true,
  ),
];

class ControlledRepository implements NoticeRepository {
  List<Notice> notices = [...fixture];
  int loads = 0;
  int bulkCalls = 0;
  bool failLoad = false;
  Completer<List<Notice>>? pendingLoad;
  final Map<String, Completer<void>> saves = {};
  Completer<void>? bulk;

  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async {
    loads++;
    if (failLoad) {
      failLoad = false;
      throw const NoticeFailure(NoticeFailureKind.load);
    }
    final result = pendingLoad == null
        ? [...notices]
        : await pendingLoad!.future;
    return result.where((notice) => !unreadOnly || !notice.isRead).toList();
  }

  @override
  Future<void> markRead(String id) async {
    final completer = Completer<void>();
    saves[id] = completer;
    await completer.future;
    notices = notices
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
  }

  @override
  Future<void> markAllRead() async {
    bulkCalls++;
    bulk = Completer<void>();
    await bulk!.future;
    notices = notices.map((n) => n.copyWith(isRead: true)).toList();
  }
}

void main() {
  late ControlledRepository repository;
  late ProviderContainer container;
  late NoticesController controller;

  NoticeBoardState state() => container.read(noticesControllerProvider);

  setUp(() {
    repository = ControlledRepository();
    container = ProviderContainer(
      overrides: [noticeRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(noticesControllerProvider.notifier);
  });

  tearDown(() => container.dispose());

  test(
    'initial load is observable and coalesces simultaneous retries',
    () async {
      repository.pendingLoad = Completer<List<Notice>>();
      final first = controller.retryLoad();
      final second = controller.retryLoad();
      await Future<void>.delayed(Duration.zero);
      expect(state().status, NoticeLoadStatus.loading);
      expect(repository.loads, 1);
      expect(identical(first, second), isTrue);
      repository.pendingLoad!.complete([...fixture]);
      await first;
      expect(state().unreadCount, 2);
      expect(state().status, NoticeLoadStatus.ready);
    },
  );

  test('failed load exposes error until explicit successful Retry', () async {
    repository.failLoad = true;
    await controller.retryLoad();
    expect(state().status, NoticeLoadStatus.error);
    expect(repository.loads, 1);
    await controller.retryLoad();
    expect(state().status, NoticeLoadStatus.ready);
    expect(repository.loads, 2);
  });

  test(
    'opening is optimistic and a double tap does not duplicate or close it',
    () async {
      await controller.retryLoad();
      final saving = controller.toggleNotice('a');
      expect(state().expandedId, 'a');
      expect(state().unreadCount, 1);
      expect(state().pendingIds, {'a'});
      await controller.toggleNotice('a');
      expect(repository.saves.length, 1);
      expect(state().expandedId, 'a');
      repository.saves['a']!.complete();
      await saving;
      expect(state().pendingIds, isEmpty);
      expect(state().unreadCount, 1);
    },
  );

  test(
    'single save failure restores the flag and retry targets the original ID',
    () async {
      await controller.retryLoad();
      final saving = controller.toggleNotice('a');
      repository.saves['a']!.completeError(
        const NoticeFailure(NoticeFailureKind.save),
      );
      await saving;
      expect(state().unreadCount, 2);
      expect(state().expandedId, 'a');
      final failure = state().failure!;
      expect(failure.noticeId, 'a');
      expect(failure.messageKey, 'save_error');
      await controller.toggleNotice('c');
      final retrying = controller.retrySave(failure);
      expect(state().expandedId, 'c');
      expect(state().unreadCount, 1);
      repository.saves['a']!.complete();
      await retrying;
      expect(state().failure, isNull);
    },
  );

  test(
    'rollback of one concurrent save preserves another successful save',
    () async {
      await controller.retryLoad();
      final first = controller.toggleNotice('a');
      final second = controller.toggleNotice('b');
      expect(state().unreadCount, 0);
      repository.saves['b']!.complete();
      await second;
      repository.saves['a']!.completeError(
        const NoticeFailure(NoticeFailureKind.save),
      );
      await first;
      expect(state().notices.first.isRead, isFalse);
      expect(state().notices[1].isRead, isTrue);
      expect(state().unreadCount, 1);
      expect(state().pendingIds, isEmpty);
    },
  );

  test('Unread keeps the opened body visible until it closes', () async {
    await controller.retryLoad();
    controller.setUnreadOnly(true);
    final saving = controller.toggleNotice('a');
    expect(state().visibleNotices.map((n) => n.id), ['a', 'b']);
    expect(state().unreadCount, 1);
    repository.saves['a']!.complete();
    await saving;
    await controller.toggleNotice('a');
    expect(state().expandedId, isNull);
    expect(state().visibleNotices.map((n) => n.id), ['b']);
  });

  test(
    'category selection preserves the global count and clears expansion',
    () async {
      await controller.retryLoad();
      await controller.toggleNotice('c');
      controller.setCategory('exams');
      expect(state().expandedId, isNull);
      expect(state().visibleNotices.map((n) => n.id), ['b']);
      expect(state().unreadCount, 2);
      controller.setCategory(null);
      expect(state().visibleNotices.length, 3);
    },
  );

  test(
    'already-read and missing IDs do not call save or change read count',
    () async {
      await controller.retryLoad();
      await controller.toggleNotice('c');
      await controller.toggleNotice('missing');
      expect(state().expandedId, 'c');
      expect(repository.saves, isEmpty);
      expect(state().unreadCount, 2);
    },
  );

  test(
    'bulk read is global, immediate and guarded against repeated calls',
    () async {
      await controller.retryLoad();
      controller.setCategory('classes');
      final saving = controller.markAllRead();
      expect(state().unreadCount, 0);
      expect(state().bulkPending, isTrue);
      await controller.markAllRead();
      await controller.toggleNotice('a');
      expect(repository.bulkCalls, 1);
      expect(repository.saves, isEmpty);
      repository.bulk!.complete();
      await saving;
      expect(state().bulkPending, isFalse);
      await controller.markAllRead();
      expect(repository.bulkCalls, 1);
    },
  );

  test(
    'bulk failure restores only previously unread flags and supports retry',
    () async {
      await controller.retryLoad();
      final saving = controller.markAllRead();
      repository.bulk!.completeError(
        const NoticeFailure(NoticeFailureKind.save),
      );
      await saving;
      expect(state().notices.map((n) => n.isRead), [false, false, true]);
      expect(state().pendingIds, isEmpty);
      expect(state().failure!.messageKey, 'bulk_save_error');
      final retrying = controller.retrySave(state().failure!);
      repository.bulk!.complete();
      await retrying;
      expect(state().unreadCount, 0);
      expect(repository.bulkCalls, 2);
    },
  );

  test(
    'bulk waits for individual writes to finish instead of overlapping them',
    () async {
      await controller.retryLoad();
      final saving = controller.toggleNotice('a');
      await controller.markAllRead();
      expect(repository.bulkCalls, 0);
      repository.saves['a']!.complete();
      await saving;
      final bulk = controller.markAllRead();
      repository.bulk!.complete();
      await bulk;
      expect(state().unreadCount, 0);
    },
  );

  test(
    'refresh waits for writes and cannot overwrite them with a stale fetch',
    () async {
      await controller.retryLoad();
      final saving = controller.toggleNotice('a');
      final refreshing = controller.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(repository.loads, 1);
      expect(state().refreshing, isTrue);
      await controller.toggleNotice('b');
      expect(repository.saves.keys, ['a']);
      repository.saves['a']!.complete();
      await saving;
      await refreshing;
      expect(repository.loads, 2);
      expect(state().unreadCount, 1);
      expect(state().refreshing, isFalse);
    },
  );

  test(
    'refresh failure can recover without losing persisted read status',
    () async {
      await controller.retryLoad();
      final saving = controller.toggleNotice('a');
      repository.saves['a']!.complete();
      await saving;
      repository.failLoad = true;
      await controller.refresh();
      expect(state().status, NoticeLoadStatus.error);
      expect(state().unreadCount, 1);
      await controller.retryLoad();
      expect(state().status, NoticeLoadStatus.ready);
      expect(state().unreadCount, 1);
    },
  );

  test(
    'snackbar Retry waits behind refresh instead of silently dropping the save',
    () async {
      await controller.retryLoad();
      final saving = controller.toggleNotice('a');
      repository.pendingLoad = Completer<List<Notice>>();
      final refreshing = controller.refresh();
      repository.saves['a']!.completeError(
        const NoticeFailure(NoticeFailureKind.save),
      );
      await saving;
      final originalSave = repository.saves['a'];
      final retrying = controller.retrySave(state().failure!);
      await Future<void>.delayed(Duration.zero);
      expect(repository.saves['a'], same(originalSave));
      repository.pendingLoad!.complete([...fixture]);
      await refreshing;
      await Future<void>.delayed(Duration.zero);
      expect(repository.saves['a'], isNot(same(originalSave)));
      expect(state().unreadCount, 1);
      repository.saves['a']!.complete();
      await retrying;
      expect(state().notices.first.isRead, isTrue);
    },
  );

  test(
    'an empty response clears an expanded item that no longer exists',
    () async {
      await controller.retryLoad();
      await controller.toggleNotice('c');
      repository.notices = [];
      await controller.refresh();
      expect(state().expandedId, isNull);
      expect(state().notices, isEmpty);
      expect(state().status, NoticeLoadStatus.ready);
    },
  );
}
