import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mendaki/core/config/app_config.dart';
import 'package:mendaki/core/services/theme_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/widgets/common/liquid_glass_button.dart';
import 'package:mendaki/widgets/common/feedback_modal.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const String githubUrl = 'https://github.com/ExoAcox/mendaki';

  Future<void> _launchGitHub(BuildContext context) async {
    final uri = Uri.parse(githubUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppSnackBar.showError(context, 'Tidak dapat membuka tautan GitHub');
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.surface,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. App Header Info Card
                  _buildAppHeaderCard(context),
                  const SizedBox(height: 8),

                  // 2. Appearance / Theme Card
                  _buildAppearanceCard(context),
                  const SizedBox(height: 16),

                  // 3. GitHub Card
                  _buildGitHubCard(context),
                  const SizedBox(height: 16),

                  // 4. Feedback Card
                  _buildFeedbackCard(context),
                  const SizedBox(height: 16),

                  // 5. Data & Atribusi Card
                  _buildAttributionCard(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
    BorderRadius? borderRadius,
  }) {
    final colors = context.appColors;
    final radius = borderRadius ?? BorderRadius.circular(22);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: colors.cardShadowColor,
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: colors.primary.withValues(
              alpha: colors.isDark ? 0.08 : 0.04,
            ),
            blurRadius: 14,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors.glassGradientColors,
                stops: const [0.0, 0.5, 1.0],
              ),
              borderRadius: radius,
              border: Border.all(
                color: colors.isDark
                    ? colors.glassBorderColor
                    : Colors.white.withValues(alpha: 0.8),
                width: 1.2,
              ),
            ),
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildAppHeaderCard(BuildContext context) {
    final colors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/mendaki_logo.png',
              width: 64,
              height: 64,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mendaki',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              fontFamily: 'Plus Jakarta Sans',
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Navigasi & Peta Gunung Offline',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colors.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              'v${AppConfig.currentVersion}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: colors.outline,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppearanceCard(BuildContext context) {
    final colors = context.appColors;

    return _buildCard(
      context,
      padding: const EdgeInsets.all(18),
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeService.themeModeNotifier,
        builder: (context, currentMode, _) {
          final isDark = currentMode == ThemeMode.dark;
          final subtitle = isDark ? 'Mode gelap aktif' : 'Mode terang aktif';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colors.primary.withValues(alpha: 0.16),
                          colors.primary.withValues(alpha: 0.06),
                        ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.isDark
                            ? colors.glassSubtleBorder
                            : Colors.white.withValues(alpha: 0.8),
                        width: 1.2,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        isDark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        size: 22,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tampilan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 12, color: colors.outline),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    _buildThemeSegment(
                      context,
                      key: const Key('theme_option_light'),
                      mode: ThemeMode.light,
                      currentMode: currentMode,
                      icon: Icons.light_mode_rounded,
                      label: 'Light',
                    ),
                    _buildThemeSegment(
                      context,
                      key: const Key('theme_option_dark'),
                      mode: ThemeMode.dark,
                      currentMode: currentMode,
                      icon: Icons.dark_mode_rounded,
                      label: 'Dark',
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildThemeSegment(
    BuildContext context, {
    required Key key,
    required ThemeMode mode,
    required ThemeMode currentMode,
    required IconData icon,
    required String label,
  }) {
    final colors = context.appColors;
    final isSelected = currentMode == mode;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(10),
          onTap: () => ThemeService.setThemeMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.primaryAction.withValues(
                      alpha: colors.isDark ? 1 : 0.8,
                    )
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: colors.primaryAction.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected ? Colors.white : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12.5,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGitHubCard(BuildContext context) {
    final colors = context.appColors;

    return _buildCard(
      context,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('more_github_card'),
          onTap: () => _launchGitHub(context),
          borderRadius: BorderRadius.circular(22),
          splashColor: colors.primary.withValues(alpha: 0.08),
          highlightColor: colors.primary.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.primary.withValues(alpha: 0.16),
                            colors.primary.withValues(alpha: 0.06),
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.isDark
                              ? colors.glassSubtleBorder
                              : Colors.white.withValues(alpha: 0.8),
                          width: 1.2,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.code_rounded,
                          size: 24,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GitHub Repository',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          Text(
                            'Kontribusi langsung ke Mendaki',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.isDark
                            ? colors.glassSubtleFill
                            : Colors.white.withValues(alpha: 0.6),
                        border: Border.all(
                          color: colors.isDark
                              ? colors.glassSubtleBorder
                              : Colors.white.withValues(alpha: 0.8),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Aplikasi panduan dan navigasi jalur pendakian gunung berbasis GPX offline untuk pendaki Indonesia. Source code terbuka dan bebas dikembangkan untuk komunitas.',
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.onSurfaceVariant.withValues(alpha: 0.85),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colors.primary.withValues(alpha: 0.12),
                        colors.primary.withValues(alpha: 0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.22),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_outline_rounded,
                        size: 15,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'https://github.com/ExoAcox/mendaki',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackCard(BuildContext context) {
    final colors = context.appColors;

    return _buildCard(
      context,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.primary.withValues(alpha: 0.16),
                      colors.primary.withValues(alpha: 0.06),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.isDark
                        ? colors.glassSubtleBorder
                        : Colors.white.withValues(alpha: 0.8),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.rate_review_outlined,
                    size: 22,
                    color: colors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Masukan & Request',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    Text(
                      'Bantu kembangkan aplikasi Mendaki',
                      style: TextStyle(fontSize: 12, color: colors.outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Punya masukan fitur baru, laporan kendala jalur GPX, atau ingin request gunung yang belum tersedia? Sampaikan langsung kepada tim pengembang.',
            style: TextStyle(
              fontSize: 13,
              color: colors.onSurfaceVariant.withValues(alpha: 0.85),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          LiquidGlassButton(
            buttonKey: const Key('more_feedback_button'),
            label: 'Kirim Masukan & Request',
            fontSize: 13.5,
            padding: const EdgeInsets.symmetric(vertical: 14),
            onTap: () => FeedbackModal.show(context, initialType: 'request'),
          ),
        ],
      ),
    );
  }

  Widget _buildAttributionCard(BuildContext context) {
    final colors = context.appColors;

    return _buildCard(
      context,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.primary.withValues(alpha: 0.14),
                      colors.primary.withValues(alpha: 0.05),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.isDark
                        ? colors.glassSubtleBorder
                        : Colors.white.withValues(alpha: 0.8),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Data & Atribusi',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '• GPX Data: Astacala, Wikiloc, Gunung Bagging\n'
            '• Map Data: © OpenStreetMap contributors\n'
            '• Map Style: © OpenTopoMap',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.6,
              color: colors.onSurfaceVariant.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
