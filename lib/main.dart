import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/dependencies.dart';
import 'app/notice_app.dart';
import 'app/settings_controller.dart';
import 'features/notices/data/dio_notice_repository.dart';
import 'features/notices/data/read_state_store.dart';
import 'features/notices/domain/debug_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  EasyLocalization.logger.enableBuildModes = [];
  final preferences = await SharedPreferences.getInstance();
  final options = DebugOptions();
  final repository = DioNoticeRepository.create(
    debugOptions: options,
    store: SharedPreferencesReadStateStore(preferences),
  );
  runApp(
    ProviderScope(
      overrides: [
        noticeRepositoryProvider.overrideWithValue(repository),
        debugOptionsProvider.overrideWithValue(options),
        preferencesProvider.overrideWithValue(preferences),
      ],
      child: EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('bn')],
        fallbackLocale: const Locale('en'),
        useOnlyLangCode: true,
        path: 'assets/translations',
        child: const NoticeApp(),
      ),
    ),
  );
}
