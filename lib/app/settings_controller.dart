import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings_controller.g.dart';

@Riverpod(keepAlive: true)
SharedPreferences preferences(Ref ref) =>
    throw StateError('Override preferencesProvider at the app boundary.');

@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  @override
  ThemeMode build() =>
      switch (ref.watch(preferencesProvider).getString('notice101.theme')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> setMode(ThemeMode value) async {
    state = value;
    try {
      await ref
          .read(preferencesProvider)
          .setString('notice101.theme', value.name);
    } on Exception {
      // Theme remains usable for this session if preference storage is full.
    }
  }
}
