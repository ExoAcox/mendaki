import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendaki/core/config/app_config.dart';
import 'package:mendaki/core/services/theme_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/screens/more_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeService.setMockMode(ThemeMode.light);
  });

  tearDown(() {
    ThemeService.setMockMode(ThemeMode.light);
  });

  group('MoreScreen Widget Tests', () {
    testWidgets(
      'renders appearance card, GitHub link, description, and Feedback button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: MoreScreen(),
          ),
        );

        // Verify app header info
        expect(find.text('Mendaki'), findsOneWidget);
        expect(find.text('v${AppConfig.currentVersion}'), findsOneWidget);

        // Verify appearance card and theme options (only Terang and Gelap)
        expect(find.text('Tampilan'), findsOneWidget);
        expect(find.text('Sistem'), findsNothing);
        expect(find.text('Terang'), findsOneWidget);
        expect(find.text('Gelap'), findsOneWidget);
        expect(find.text('Mode terang aktif'), findsOneWidget);

        // Verify GitHub card and description
        expect(find.text('GitHub Repository'), findsOneWidget);
        expect(find.text('https://github.com/ExoAcox/mendaki'), findsOneWidget);
        expect(
          find.textContaining(
            'Aplikasi panduan dan navigasi jalur pendakian gunung',
          ),
          findsOneWidget,
        );

        // Verify Feedback section and button
        expect(find.text('Kirim Masukan & Request'), findsWidgets);
        expect(find.byKey(const Key('more_feedback_button')), findsOneWidget);

        // Verify Attribution section
        expect(find.text('Data & Atribusi'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping theme options updates ThemeService and switches Theme brightness',
      (WidgetTester tester) async {
        late Brightness observedBrightness;

        await tester.pumpWidget(
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeService.themeModeNotifier,
            builder: (context, themeMode, _) {
              return MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                home: Builder(
                  builder: (innerContext) {
                    observedBrightness = Theme.of(innerContext).brightness;
                    return const MoreScreen();
                  },
                ),
              );
            },
          ),
        );

        // Switch to Dark mode
        await tester.tap(find.byKey(const Key('theme_option_dark')));
        await tester.pumpAndSettle();
        expect(ThemeService.themeModeNotifier.value, ThemeMode.dark);
        expect(observedBrightness, Brightness.dark);
        expect(find.text('Mode gelap aktif'), findsOneWidget);

        // Switch to Light mode
        await tester.tap(find.byKey(const Key('theme_option_light')));
        await tester.pumpAndSettle();
        expect(ThemeService.themeModeNotifier.value, ThemeMode.light);
        expect(observedBrightness, Brightness.light);
        expect(find.text('Mode terang aktif'), findsOneWidget);
      },
    );
  });
}
