import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppPalette {
  final bool isDark;
  final Color primary;
  final Color primaryAction;
  final Color primaryActionMid;
  final Color primaryContainer;
  final Color onPrimary;
  final Color onPrimaryContainer;

  final Color surface;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;

  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  final Color secondary;
  final Color error;

  final List<Color> glassGradientColors;
  final Color glassBorderColor;
  final Color glassSubtleFill;
  final Color glassSubtleBorder;
  final Color cardShadowColor;

  const AppPalette({
    required this.isDark,
    required this.primary,
    required this.primaryAction,
    required this.primaryActionMid,
    required this.primaryContainer,
    required this.onPrimary,
    required this.onPrimaryContainer,
    required this.surface,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.secondary,
    required this.error,
    required this.glassGradientColors,
    required this.glassBorderColor,
    required this.glassSubtleFill,
    required this.glassSubtleBorder,
    required this.cardShadowColor,
  });

  static final AppPalette light = AppPalette(
    isDark: false,
    primary: AppTheme.primary,
    primaryAction: const Color(0xFF0F5238),
    primaryActionMid: const Color(0xFF1E523C),
    primaryContainer: AppTheme.primaryContainer,
    onPrimary: AppTheme.onPrimary,
    onPrimaryContainer: AppTheme.onPrimaryContainer,
    surface: AppTheme.surface,
    surfaceContainerLowest: AppTheme.surfaceContainerLowest,
    surfaceContainerLow: AppTheme.surfaceContainerLow,
    surfaceContainer: AppTheme.surfaceContainer,
    surfaceContainerHigh: AppTheme.surfaceContainerHigh,
    onSurface: AppTheme.onSurface,
    onSurfaceVariant: AppTheme.onSurfaceVariant,
    outline: AppTheme.outline,
    outlineVariant: AppTheme.outlineVariant,
    secondary: AppTheme.secondary,
    error: AppTheme.error,
    glassGradientColors: [
      Colors.white.withValues(alpha: 0.88),
      Colors.white.withValues(alpha: 0.65),
      Colors.white.withValues(alpha: 0.78),
    ],
    glassBorderColor: Colors.white.withValues(alpha: 0.65),
    glassSubtleFill: Colors.white.withValues(alpha: 0.55),
    glassSubtleBorder: Colors.white.withValues(alpha: 0.80),
    cardShadowColor: Colors.black.withValues(alpha: 0.06),
  );

  static final AppPalette dark = AppPalette(
    isDark: true,
    primary: const Color(0xFF52B788),
    primaryAction: const Color(0xFF1B6B4A),
    primaryActionMid: const Color(0xFF134E36),
    primaryContainer: const Color(0xFF1B4332),
    onPrimary: const Color(0xFFFFFFFF),
    onPrimaryContainer: const Color(0xFFA8E7C5),
    surface: const Color(0xFF0D1412),
    surfaceContainerLowest: const Color(0xFF141D1A),
    surfaceContainerLow: const Color(0xFF1A2521),
    surfaceContainer: const Color(0xFF212E29),
    surfaceContainerHigh: const Color(0xFF2A3A34),
    onSurface: const Color(0xFFEAF2EE),
    onSurfaceVariant: const Color(0xFFAAB8B1),
    outline: const Color(0xFF7D8C85),
    outlineVariant: const Color(0xFF2E3D37),
    secondary: const Color(0xFFFF8A6B),
    error: const Color(0xFFF87171),
    glassGradientColors: [
      const Color(0xFF1B2723).withValues(alpha: 0.90),
      const Color(0xFF121C19).withValues(alpha: 0.78),
      const Color(0xFF17221E).withValues(alpha: 0.86),
    ],
    glassBorderColor: Colors.white.withValues(alpha: 0.12),
    glassSubtleFill: Colors.white.withValues(alpha: 0.08),
    glassSubtleBorder: Colors.white.withValues(alpha: 0.14),
    cardShadowColor: Colors.black.withValues(alpha: 0.35),
  );
}

extension AppThemeContext on BuildContext {
  AppPalette get appColors =>
      Theme.of(this).brightness == Brightness.dark
          ? AppPalette.dark
          : AppPalette.light;
}

class AppTheme {
  // Stitch Material Theme Colors
  static const Color primary = Color(0xFF0F5238);
  static const Color primaryContainer = Color(0xFF2D6A4F);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFFA8E7C5);

  static const Color surface = Color(0xFFF9F9FF);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF0F3FF);
  static const Color surfaceContainer = Color(0xFFE7EEFF);
  static const Color surfaceContainerHigh = Color(0xFFDEE8FF);

  static const Color onSurface = Color(0xFF111C2D);
  static const Color onSurfaceVariant = Color(0xFF404943);
  static const Color outline = Color(0xFF707973);
  static const Color outlineVariant = Color(0xFFBFC9C1);

  static const Color secondary = Color(0xFFA33D23);
  static const Color secondaryContainer = Color(0xFFFF8162);
  static const Color onSecondary = Color(0xFFFFFFFF);

  static const Color tertiary = Color(0xFF005236);
  static const Color tertiaryFixed = Color(0xFF92F7C3);
  static const Color tertiaryFixedDim = Color(0xFF75DAA8);

  static const Color error = Color(0xFFBA1A1A);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: surface,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: secondary,
        onSecondary: onSecondary,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: Color(0xFF731A04),
        tertiary: tertiary,
        onTertiary: Color(0xFFFFFFFF),
        error: error,
        onError: Color(0xFFFFFFFF),
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        outlineVariant: outlineVariant,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: surfaceContainerLowest,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(
        color: outlineVariant,
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return null;
        }),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
    );
  }

  static ThemeData get darkTheme {
    const darkSurface = Color(0xFF0D1412);
    const darkContainerLowest = Color(0xFF141D1A);
    const darkPrimary = Color(0xFF52B788);
    const darkPrimaryContainer = Color(0xFF1B4332);
    const darkOnSurface = Color(0xFFEAF2EE);
    const darkOnSurfaceVariant = Color(0xFFAAB8B1);
    const darkOutline = Color(0xFF7D8C85);
    const darkOutlineVariant = Color(0xFF2E3D37);
    const darkSecondary = Color(0xFFFF8A6B);
    const darkError = Color(0xFFF87171);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkSurface,
      colorScheme: const ColorScheme.dark(
        primary: darkPrimary,
        onPrimary: onPrimary,
        primaryContainer: darkPrimaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: darkSecondary,
        onSecondary: Color(0xFF3E1207),
        secondaryContainer: Color(0xFF731A04),
        onSecondaryContainer: Color(0xFFFFDAD1),
        tertiary: Color(0xFF75DAA8),
        onTertiary: Color(0xFF003824),
        error: darkError,
        onError: Color(0xFF450A0A),
        surface: darkSurface,
        onSurface: darkOnSurface,
        onSurfaceVariant: darkOnSurfaceVariant,
        outline: darkOutline,
        outlineVariant: darkOutlineVariant,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkOnSurface,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: darkContainerLowest,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(
        color: darkOutlineVariant,
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF1B6B4A);
          }
          return null;
        }),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
    );
  }
}
