import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static const String _keyThemeMode = 'app_theme_mode';

  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  static ThemeMode get currentMode => themeModeNotifier.value;

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_keyThemeMode);
      themeModeNotifier.value = _parseMode(value);
    } catch (_) {
      themeModeNotifier.value = ThemeMode.light;
    }
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    final normalized =
        mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    themeModeNotifier.value = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyThemeMode, _serializeMode(normalized));
    } catch (_) {}
  }

  static ThemeMode _parseMode(String? value) {
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  static String _serializeMode(ThemeMode mode) {
    return mode == ThemeMode.dark ? 'dark' : 'light';
  }

  /// Untuk keperluan testing
  static void setMockMode(ThemeMode mode) {
    final normalized =
        mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    themeModeNotifier.value = normalized;
  }
}
