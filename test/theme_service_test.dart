import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendaki/core/services/theme_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeService.setMockMode(ThemeMode.light);
  });

  tearDown(() {
    ThemeService.setMockMode(ThemeMode.light);
  });

  group('ThemeService Tests', () {
    test('defaults to ThemeMode.light', () async {
      await ThemeService.init();
      expect(ThemeService.currentMode, ThemeMode.light);
      expect(ThemeService.themeModeNotifier.value, ThemeMode.light);
    });

    test('setThemeMode updates notifier synchronously and persists', () async {
      await ThemeService.setThemeMode(ThemeMode.dark);
      expect(ThemeService.currentMode, ThemeMode.dark);
      expect(ThemeService.themeModeNotifier.value, ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), 'dark');

      await ThemeService.setThemeMode(ThemeMode.light);
      expect(ThemeService.currentMode, ThemeMode.light);
      expect(prefs.getString('app_theme_mode'), 'light');

      await ThemeService.setThemeMode(ThemeMode.system);
      expect(ThemeService.currentMode, ThemeMode.light);
      expect(prefs.getString('app_theme_mode'), 'light');
    });

    test('init restores light mode from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'light'});
      await ThemeService.init();
      expect(ThemeService.currentMode, ThemeMode.light);
    });

    test('init restores dark mode from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      await ThemeService.init();
      expect(ThemeService.currentMode, ThemeMode.dark);
    });

    test('init falls back to light mode on stored system value', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'system'});
      await ThemeService.init();
      expect(ThemeService.currentMode, ThemeMode.light);
    });

    test('init falls back to light mode on invalid stored value', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'invalid'});
      await ThemeService.init();
      expect(ThemeService.currentMode, ThemeMode.light);
    });
  });
}
