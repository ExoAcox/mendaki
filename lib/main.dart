import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/services/download_service.dart';
import 'core/services/supabase_service.dart';
import 'core/services/mountain_sort_service.dart';
import 'core/services/theme_service.dart';
import 'core/services/view_preference_service.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Info: .env file not loaded: $e");
  }

  await DownloadService.instance.initialize();
  await SupabaseService.initialize();
  await ViewPreferenceService.init();
  await MountainSortService.init();
  await ThemeService.init();
  runApp(const MendakiApp());
}

class MendakiApp extends StatelessWidget {
  const MendakiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Mendaki - Trakking Maps Gunung Indonesia',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const MainScreen(),
        );
      },
    );
  }
}
