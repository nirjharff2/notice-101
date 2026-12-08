import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/notices/presentation/notice_board_screen.dart';
import 'settings_controller.dart';

final _router = GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const NoticeBoardScreen())],
);

class NoticeApp extends ConsumerWidget {
  const NoticeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => 'app_name'.tr(),
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ref.watch(themeModeControllerProvider),
    locale: context.locale,
    supportedLocales: context.supportedLocales,
    localizationsDelegates: [
      ...context.localizationDelegates,
      ...GlobalMaterialLocalizations.delegates,
    ],
    builder: (context, child) =>
        MaterialUiCompatibilityBridge(child: child ?? const SizedBox.shrink()),
    routerConfig: _router,
  );
}
