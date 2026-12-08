import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/app/dependencies.dart';
import 'package:notice_101/app/settings_controller.dart';
import 'package:notice_101/core/theme/app_theme.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notice_repository.dart';
import 'package:notice_101/features/notices/presentation/notice_board_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _unread = Notice(
  id: 'n_001',
  category: 'classes',
  titleEn: 'Class rescheduled',
  titleBn: 'ক্লাসের সময় পরিবর্তন',
  bodyEn: "Tomorrow's Math class moves from 4 PM to 5 PM.",
  bodyBn: 'আগামীকালের গণিত ক্লাস বিকাল ৪টার বদলে ৫টায় হবে।',
  publishedAt: '09:45:00',
  isRead: false,
);
const _read = Notice(
  id: 'n_002',
  category: 'general',
  titleEn: 'Holiday notice',
  titleBn: 'ছুটির বিজ্ঞপ্তি',
  bodyEn: 'Classes will be off on Monday for the national holiday.',
  bodyBn: 'জাতীয় ছুটির কারণে সোমবার ক্লাস বন্ধ থাকবে।',
  publishedAt: '11:59:59',
  isRead: true,
);
const _newArrival = Notice(
  id: 'n_003',
  category: 'exams',
  titleEn: 'Exam reminder',
  titleBn: 'পরীক্ষার অনুস্মারক',
  bodyEn: 'Model Test 2 starts tomorrow at 10 AM.',
  bodyBn: 'মডেল টেস্ট ২ আগামীকাল সকাল ১০টায় শুরু হবে।',
  publishedAt: '16:00:01',
  isRead: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('skeleton remains visible at 4.9 seconds and completes at five', (
    tester,
  ) async {
    final repository = _NoticeRepositoryFake(
      notices: [_unread, _read],
      loadDelay: const Duration(seconds: 5),
    );
    await _mount(tester, repository);

    expect(find.byKey(const ValueKey('loading-state')), findsOneWidget);
    expect(find.byKey(const ValueKey('notice-n_001')), findsNothing);
    await tester.pump(const Duration(milliseconds: 4900));
    expect(find.byKey(const ValueKey('loading-state')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(repository.fetchCalls, 1);
    expect(find.byKey(const ValueKey('loading-state')), findsNothing);
    expect(find.byKey(const ValueKey('notice-n_001')), findsOneWidget);
  });

  testWidgets(
    'card opens inline, updates immediately, rolls back and retries',
    (tester) async {
      final repository = _NoticeRepositoryFake(notices: [_unread, _read])
        ..failNextSave = true;
      await _mount(tester, repository);
      await _finishLoad(tester, repository);
      final card = find.byKey(const ValueKey('notice-n_001'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();

      expect(find.byKey(const ValueKey('expanded-n_001')), findsOneWidget);
      expect(find.text(_unread.bodyEn), findsOneWidget);
      expect(find.text('0 unread'), findsOneWidget);
      expect(repository.singleSaveCalls, 1);
      expect(repository.notices.first.isRead, isFalse);

      await tester.pump(repository.saveDelay);
      await tester.pump();
      expect(find.byKey(const ValueKey('expanded-n_001')), findsOneWidget);
      expect(find.text('1 unread'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('save-failure-snackbar')),
        findsOneWidget,
      );
      expect(
        find.text("Couldn't mark as read. Your notice is still unread."),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.text('0 unread'), findsOneWidget);
      await tester.pump(repository.saveDelay);
      await tester.pumpAndSettle();
      expect(repository.singleSaveCalls, 2);
      expect(repository.notices.first.isRead, isTrue);
      expect(find.byKey(const ValueKey('notice-board')), findsOneWidget);
      expect(find.byKey(const ValueKey('expanded-n_001')), findsOneWidget);
    },
  );

  testWidgets('opening an already-read notice makes no save request', (
    tester,
  ) async {
    final repository = _NoticeRepositoryFake(notices: [_read]);
    await _mount(tester, repository);
    await _finishLoad(tester, repository);
    final card = find.byKey(const ValueKey('notice-n_002'));
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('expanded-n_002')), findsOneWidget);
    expect(find.text(_read.bodyEn), findsOneWidget);
    expect(repository.singleSaveCalls, 0);
    await tester.ensureVisible(find.text('Close notice'));
    await tester.pump();
    await tester.tap(find.text('Close notice'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('expanded-n_002')), findsNothing);
  });

  testWidgets('empty dataset has a dedicated empty view', (tester) async {
    final repository = _NoticeRepositoryFake(notices: []);
    await _mount(tester, repository);
    await _finishLoad(tester, repository);

    expect(find.byKey(const ValueKey('empty-state')), findsOneWidget);
    expect(find.text('A little quiet, for now'), findsOneWidget);
    expect(find.byKey(const ValueKey('caught-up-state')), findsNothing);
  });

  testWidgets('Unread view shows caught-up copy when everything is read', (
    tester,
  ) async {
    final repository = _NoticeRepositoryFake(notices: [_read]);
    await _mount(tester, repository);
    await _finishLoad(tester, repository);
    await tester.tap(find.byKey(const ValueKey('filter-unread')));
    await tester.pump();

    expect(find.byKey(const ValueKey('caught-up-state')), findsOneWidget);
    expect(find.text("You're all caught up"), findsOneWidget);
    expect(repository.singleSaveCalls, 0);
  });

  testWidgets(
    'empty category does not imply all global unread notices are read',
    (tester) async {
      final repository = _NoticeRepositoryFake(notices: [_unread, _read]);
      await _mount(tester, repository);
      await _finishLoad(tester, repository);
      await tester.tap(find.byKey(const ValueKey('filter-unread')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('category-general')),
      );
      await tester.tap(find.byKey(const ValueKey('category-general')));
      await tester.pump();

      expect(find.byKey(const ValueKey('caught-up-state')), findsNothing);
      expect(find.text('Nothing here just yet'), findsOneWidget);
      expect(find.text('1 unread'), findsOneWidget);
    },
  );

  testWidgets(
    'Mark all read is global, optimistic, and recoverable on failure',
    (tester) async {
      final repository = _NoticeRepositoryFake(notices: [_unread, _newArrival])
        ..failNextSave = true;
      await _mount(tester, repository);
      await _finishLoad(tester, repository);
      await tester.tap(find.byKey(const ValueKey('filter-unread')));
      await tester.tap(find.byKey(const ValueKey('category-classes')));
      await tester.tap(find.byKey(const ValueKey('mark-all-read')));
      await tester.pump();

      expect(find.text('0 unread'), findsOneWidget);
      expect(find.byKey(const ValueKey('caught-up-state')), findsOneWidget);
      await tester.pump(repository.saveDelay);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2 unread'), findsOneWidget);
      expect(find.byKey(const ValueKey('notice-n_001')), findsOneWidget);
      expect(
        find.text("Couldn't save those changes. Your unread notices are back."),
        findsOneWidget,
      );

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.byKey(const ValueKey('caught-up-state')), findsOneWidget);
      await tester.pump(repository.saveDelay);
      await tester.pumpAndSettle();
      expect(repository.bulkSaveCalls, 2);
      expect(repository.notices.every((notice) => notice.isRead), isTrue);
    },
  );

  testWidgets('load error offers Retry and recovers on the next request', (
    tester,
  ) async {
    final repository = _NoticeRepositoryFake(notices: [_unread])
      ..failNextLoad = true;
    await _mount(tester, repository);
    await _finishLoad(tester, repository);

    expect(find.byKey(const ValueKey('error-state')), findsOneWidget);
    final retry = find.byKey(const ValueKey('retry-load'));
    await tester.ensureVisible(retry);
    await tester.pump();
    await tester.tap(retry);
    await _finishLoad(tester, repository);

    expect(repository.fetchCalls, 2);
    expect(find.byKey(const ValueKey('error-state')), findsNothing);
    expect(find.byKey(const ValueKey('notice-n_001')), findsOneWidget);
  });

  testWidgets(
    'pull to refresh fetches again while preserving existing notices',
    (tester) async {
      final repository = _NoticeRepositoryFake(notices: [_unread]);
      await _mount(tester, repository);
      await _finishLoad(tester, repository);
      repository
        ..loadDelay = const Duration(seconds: 5)
        ..notices = [_unread, _newArrival];

      await tester.dragFrom(const Offset(195, 150), const Offset(0, 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(repository.fetchCalls, 2);
      expect(find.byKey(const ValueKey('notice-n_001')), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('notice-n_003')), findsOneWidget);
      expect(find.text('2 unread'), findsOneWidget);
    },
  );

  testWidgets(
    'language and theme controls render Bangla content in dark mode',
    (tester) async {
      final repository = _NoticeRepositoryFake(notices: [_unread]);
      await _mount(tester, repository);
      await _finishLoad(tester, repository);
      await tester.tap(find.byKey(const ValueKey('language-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme-toggle')));
      await tester.pumpAndSettle();

      expect(find.text('নোটিশ বোর্ড'), findsOneWidget);
      expect(find.text(_unread.titleBn), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byKey(const ValueKey('notice-board'))))
            .brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final locale in ['en', 'bn']) {
    testWidgets(
      '320px and 2x text stay usable in $locale, including expansion',
      (tester) async {
        final repository = _NoticeRepositoryFake(notices: [_unread, _read]);
        await _mount(
          tester,
          repository,
          size: const Size(320, 900),
          locale: Locale(locale),
          textScale: 2,
        );
        await _finishLoad(tester, repository);
        expect(tester.takeException(), isNull);

        final card = find.byKey(const ValueKey('notice-n_001'));
        await tester.scrollUntilVisible(
          card,
          300,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('notice-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pump();
        await tester.tap(card);
        await tester.pump(repository.saveDelay);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('expanded-n_001')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _mount(
  WidgetTester tester,
  _NoticeRepositoryFake repository, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  SharedPreferences.setMockInitialValues({'notice101.theme': 'light'});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('bn')],
      startLocale: locale,
      fallbackLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      assetLoader: const _FileLocaleLoader(),
      child: ProviderScope(
        overrides: [
          noticeRepositoryProvider.overrideWithValue(repository),
          preferencesProvider.overrideWithValue(preferences),
        ],
        child: Consumer(
          builder: (context, ref, child) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: [
              ...context.localizationDelegates,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ref.watch(themeModeControllerProvider),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const NoticeBoardScreen(),
          ),
        ),
      ),
    ),
  );
  // Resolve localization/provider microtasks without advancing the fake clock.
  for (var i = 0; i < 10 && repository.fetchCalls == 0; i++) {
    await tester.pump();
  }
  expect(repository.fetchCalls, 1);
}

Future<void> _finishLoad(
  WidgetTester tester,
  _NoticeRepositoryFake repository,
) async {
  await tester.pump(repository.loadDelay);
  await tester.pump();
}

class _FileLocaleLoader extends AssetLoader {
  const _FileLocaleLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) =>
      Future<Map<String, dynamic>>.value(
        jsonDecode(File('$path/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>,
      );
}

class _NoticeRepositoryFake implements NoticeRepository {
  _NoticeRepositoryFake({
    required this.notices,
    this.loadDelay = Duration.zero,
  });

  List<Notice> notices;
  Duration loadDelay;
  final Duration saveDelay = const Duration(milliseconds: 600);
  bool failNextLoad = false;
  bool failNextSave = false;
  int fetchCalls = 0;
  int singleSaveCalls = 0;
  int bulkSaveCalls = 0;

  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async {
    fetchCalls++;
    await Future<void>.delayed(loadDelay);
    if (failNextLoad) {
      failNextLoad = false;
      throw const NoticeFailure(NoticeFailureKind.load);
    }
    return notices.where((notice) => !unreadOnly || !notice.isRead).toList();
  }

  @override
  Future<void> markRead(String id) async {
    singleSaveCalls++;
    await Future<void>.delayed(saveDelay);
    _checkSaveFailure();
    notices = [
      for (final notice in notices)
        notice.id == id ? notice.copyWith(isRead: true) : notice,
    ];
  }

  @override
  Future<void> markAllRead() async {
    bulkSaveCalls++;
    await Future<void>.delayed(saveDelay);
    _checkSaveFailure();
    notices = [for (final notice in notices) notice.copyWith(isRead: true)];
  }

  void _checkSaveFailure() {
    if (failNextSave) {
      failNextSave = false;
      throw const NoticeFailure(NoticeFailureKind.save);
    }
  }
}
