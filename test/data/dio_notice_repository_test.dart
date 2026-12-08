import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/data/dio_notice_repository.dart';
import 'package:notice_101/features/notices/data/network_status.dart';
import 'package:notice_101/features/notices/data/read_state_store.dart';
import 'package:notice_101/features/notices/domain/debug_options.dart';
import 'package:notice_101/features/notices/domain/notice_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixture = File('assets/data/notices.json').readAsStringSync();
  late DebugOptions debug;
  late MemoryReadStateStore store;
  late FixedNetworkStatus network;

  DioNoticeRepository createRepository({
    ReadStateStore? readStateStore,
    String? seedJson,
    Duration loadDelay = Duration.zero,
    Duration saveDelay = Duration.zero,
  }) {
    final repository = DioNoticeRepository.create(
      debugOptions: debug,
      store: readStateStore ?? store,
      networkStatus: network,
      seedJson: seedJson ?? fixture,
      loadDelay: loadDelay,
      saveDelay: saveDelay,
    );
    addTearDown(repository.dispose);
    return repository;
  }

  setUp(() {
    debug = DebugOptions();
    store = MemoryReadStateStore();
    network = FixedNetworkStatus();
  });

  test('fixture contains twelve distinct, bilingual notices', () async {
    final notices = await createRepository().fetchNotices();

    expect(notices, hasLength(12));
    expect(notices.map((notice) => notice.id).toSet(), hasLength(12));
    for (final notice in notices) {
      expect(notice.title('en'), isNotEmpty);
      expect(notice.body('en'), isNotEmpty);
      expect(RegExp(r'[\u0980-\u09FF]').hasMatch(notice.title('bn')), isTrue);
      expect(RegExp(r'[\u0980-\u09FF]').hasMatch(notice.body('bn')), isTrue);
      expect(notice.title('unknown'), notice.titleEn);
    }
    expect(notices.where((notice) => !notice.isRead), hasLength(7));
  });

  testWidgets('the default API delay remains pending for all five seconds', (
    tester,
  ) async {
    // Omit loadDelay to test the actual production default.
    final repository = DioNoticeRepository.create(
      debugOptions: debug,
      store: store,
      networkStatus: network,
      seedJson: fixture,
    );
    addTearDown(repository.dispose);
    var completed = false;
    unawaited(repository.fetchNotices().then((_) => completed = true));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 4999));
    expect(completed, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(completed, isTrue);
  });

  test(
    'unread endpoint returns only unread records and respects saves',
    () async {
      final repository = createRepository();
      final before = await repository.fetchNotices(unreadOnly: true);
      expect(before, isNotEmpty);
      expect(before.every((notice) => !notice.isRead), isTrue);

      await repository.markRead('n_001');
      final after = await repository.fetchNotices(unreadOnly: true);
      expect(after, hasLength(before.length - 1));
      expect(after.any((notice) => notice.id == 'n_001'), isFalse);
    },
  );

  test(
    'successful read survives a completely new API and repository',
    () async {
      final first = createRepository();
      await first.markRead('n_001');

      final reopened = createRepository();
      final notices = await reopened.fetchNotices();
      expect(
        notices.singleWhere((notice) => notice.id == 'n_001').isRead,
        isTrue,
      );
      expect(
        notices.singleWhere((notice) => notice.id == 'n_003').isRead,
        isFalse,
      );
    },
  );

  test('mark all persists every flag and survives recreation', () async {
    final repository = createRepository();
    await repository.markAllRead();

    expect(await repository.fetchNotices(unreadOnly: true), isEmpty);
    expect(await createRepository().fetchNotices(unreadOnly: true), isEmpty);
    expect(await store.read(), hasLength(12));
    expect((await store.read()).values.every((isRead) => isRead), isTrue);
  });

  test(
    'load failure is consumed once and the same request can retry',
    () async {
      final repository = createRepository();
      debug.failNextLoad = true;

      await expectLater(
        repository.fetchNotices(),
        throwsA(_failure(NoticeFailureKind.load)),
      );
      expect(debug.failNextLoad, isFalse);
      expect(await repository.fetchNotices(), hasLength(12));
    },
  );

  test(
    'single save failure changes neither API nor storage; retry works',
    () async {
      final repository = createRepository();
      debug.failNextSave = true;

      await expectLater(
        repository.markRead('n_001'),
        throwsA(_failure(NoticeFailureKind.save)),
      );
      expect(debug.failNextSave, isFalse);
      final afterFailure = await repository.fetchNotices();
      expect(
        afterFailure.singleWhere((notice) => notice.id == 'n_001').isRead,
        isFalse,
      );
      expect(await store.read(), isEmpty);

      await repository.markRead('n_001');
      expect((await store.read())['n_001'], isTrue);
    },
  );

  test(
    'bulk save failure leaves the original mixture of read flags intact',
    () async {
      final repository = createRepository();
      final before = await repository.fetchNotices();
      debug.failNextSave = true;

      await expectLater(
        repository.markAllRead(),
        throwsA(_failure(NoticeFailureKind.save)),
      );
      expect(await repository.fetchNotices(), before);
      expect(await store.read(), isEmpty);

      await repository.markAllRead();
      expect(await repository.fetchNotices(unreadOnly: true), isEmpty);
    },
  );

  test(
    'a storage failure cannot leak into the API or a new repository',
    () async {
      final failingStore = _FailingStore();
      final repository = createRepository(readStateStore: failingStore);
      final before = await repository.fetchNotices();
      failingStore.failNextWrite = true;

      await expectLater(
        repository.markRead('n_001'),
        throwsA(_failure(NoticeFailureKind.storage)),
      );
      expect(await repository.fetchNotices(), before);
      expect(
        await createRepository(readStateStore: failingStore).fetchNotices(),
        before,
      );
      await repository.markRead('n_001');
      expect((await failingStore.read())['n_001'], isTrue);
    },
  );

  test('a failed storage write also rolls back every bulk flag', () async {
    final failingStore = _FailingStore();
    final repository = createRepository(readStateStore: failingStore);
    final before = await repository.fetchNotices();
    failingStore.failNextWrite = true;

    await expectLater(
      repository.markAllRead(),
      throwsA(_failure(NoticeFailureKind.storage)),
    );
    expect(await repository.fetchNotices(), before);
    expect(await failingStore.read(), isEmpty);
  });

  test(
    'concurrent writes serialize without losing either persisted change',
    () async {
      final blockingStore = _BlockingStore();
      final repository = createRepository(readStateStore: blockingStore);
      await repository.fetchNotices();
      final firstWrite = repository.markRead('n_001');
      await blockingStore.started.future;
      final secondWrite = repository.markRead('n_003');
      final refreshed = repository.fetchNotices();

      blockingStore.release.complete();
      await Future.wait([firstWrite, secondWrite]);
      final notices = await refreshed;

      expect(
        notices.singleWhere((notice) => notice.id == 'n_001').isRead,
        isTrue,
      );
      expect(
        notices.singleWhere((notice) => notice.id == 'n_003').isRead,
        isTrue,
      );
      final persisted = await blockingStore.read();
      expect(persisted['n_001'], isTrue);
      expect(persisted['n_003'], isTrue);
    },
  );

  test('repeated successful writes are idempotent', () async {
    final countedStore = _FailingStore();
    final repository = createRepository(readStateStore: countedStore);

    await repository.markRead('n_001');
    await repository.markRead('n_001');
    expect(countedStore.writeCount, 1);
    await repository.markAllRead();
    await repository.markAllRead();
    expect(countedStore.writeCount, 2);
  });

  test('offline load and save fail and reconnect allows retry', () async {
    final repository = createRepository();
    final before = await repository.fetchNotices();
    network.online = false;

    await expectLater(
      repository.fetchNotices(),
      throwsA(_failure(NoticeFailureKind.offline)),
    );
    await expectLater(
      repository.markRead('n_001'),
      throwsA(_failure(NoticeFailureKind.offline)),
    );
    network.online = true;
    expect(await repository.fetchNotices(), before);
    await repository.markRead('n_001');
    expect((await store.read())['n_001'], isTrue);
  });

  test('demo offline switch and empty response are reversible', () async {
    final repository = createRepository();
    debug.simulateOffline = true;
    await expectLater(
      repository.fetchNotices(),
      throwsA(_failure(NoticeFailureKind.offline)),
    );
    debug.simulateOffline = false;
    debug.emptyResponse = true;
    expect(await repository.fetchNotices(), isEmpty);
    debug.emptyResponse = false;
    expect(await repository.fetchNotices(), hasLength(12));
  });

  test('a valid empty fixture returns an empty list', () async {
    final repository = createRepository(seedJson: '{"notices": []}');
    expect(await repository.fetchNotices(), isEmpty);
  });

  test('malformed fixture and unknown IDs become typed failures', () async {
    await expectLater(
      createRepository(seedJson: '{"notices": [{}]}').fetchNotices(),
      throwsA(_failure(NoticeFailureKind.invalidData)),
    );
    await expectLater(
      createRepository().markRead('missing'),
      throwsA(_failure(NoticeFailureKind.notFound)),
    );
  });

  test('duplicate IDs are rejected before any flags can be saved', () async {
    final decoded = jsonDecode(fixture) as Map<String, dynamic>;
    final rows = decoded['notices'] as List<dynamic>;
    rows[1] = rows[0];

    await expectLater(
      createRepository(seedJson: jsonEncode(decoded)).fetchNotices(),
      throwsA(_failure(NoticeFailureKind.invalidData)),
    );
    expect(await store.read(), isEmpty);
  });

  test(
    'shared preferences persists one complete versioned flag snapshot',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final persistedStore = SharedPreferencesReadStateStore(preferences);
      final repository = createRepository(readStateStore: persistedStore);
      await repository.markRead('n_001');

      final recreatedStore = SharedPreferencesReadStateStore(preferences);
      final recreated = createRepository(readStateStore: recreatedStore);
      final notices = await recreated.fetchNotices();
      expect(
        notices.singleWhere((notice) => notice.id == 'n_001').isRead,
        isTrue,
      );
      final encoded = preferences.getString(
        SharedPreferencesReadStateStore.storageKey,
      );
      expect((jsonDecode(encoded!) as Map<String, dynamic>), hasLength(12));
    },
  );

  test('invalid persisted values do not silently become read flags', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesReadStateStore.storageKey: '{"n_001":"true"}',
    });
    final preferences = await SharedPreferences.getInstance();
    final repository = createRepository(
      readStateStore: SharedPreferencesReadStateStore(preferences),
    );
    await expectLater(
      repository.fetchNotices(),
      throwsA(_failure(NoticeFailureKind.storage)),
    );

    await preferences.remove(SharedPreferencesReadStateStore.storageKey);
    expect(await repository.fetchNotices(), hasLength(12));
  });
}

Matcher _failure(NoticeFailureKind kind) =>
    isA<NoticeFailure>().having((error) => error.kind, 'kind', kind);

class _FailingStore extends MemoryReadStateStore {
  bool failNextWrite = false;
  int writeCount = 0;

  @override
  Future<void> write(Map<String, bool> flags) async {
    writeCount++;
    if (failNextWrite) {
      failNextWrite = false;
      throw const NoticeFailure(NoticeFailureKind.storage);
    }
    await super.write(flags);
  }
}

class _BlockingStore extends MemoryReadStateStore {
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> write(Map<String, bool> flags) async {
    if (!started.isCompleted) {
      started.complete();
      await release.future;
    }
    await super.write(flags);
  }
}
