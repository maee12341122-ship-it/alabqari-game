import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:alabqari/core/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('settings controller loads defaults and persists bounded preferences', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final settings = AppSettingsController.instance;

    await settings.load();
    expect(settings.themePreference, 'light');
    expect(settings.themeMode, ThemeMode.light);
    expect(settings.textScale, 1);
    expect(settings.soundEnabled, isTrue);
    expect(settings.hapticsEnabled, isTrue);

    await settings.setThemePreference('dark');
    await settings.setTextScale(1.8);
    await settings.setSoundEnabled(false);
    await settings.setHapticsEnabled(false);
    await settings.setReduceMotion(true);
    await settings.setHighContrast(true);

    expect(settings.themePreference, 'light');
    expect(settings.themeMode, ThemeMode.light);
    expect(settings.textScale, 1.3);
    expect(settings.soundEnabled, isFalse);
    expect(settings.hapticsEnabled, isFalse);
    expect(settings.reduceMotion, isTrue);
    expect(settings.highContrast, isTrue);
  });
}
