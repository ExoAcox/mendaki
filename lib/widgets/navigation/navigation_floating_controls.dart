import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/widgets/navigation/navigation_floating_button.dart';
import 'package:mendaki/widgets/map/map_marker.dart';

/// Single unified chip di bagian paling bawah yang menampilkan 3 info navigasi:
/// 1. Waktu berlalu (Elapsed time)
/// 2. Ketinggian saat ini (Altitude mdpl)
/// 3. Jarak yang dilalui (Distance walked) dengan ikon kaki
class NavigationMetricsChip extends StatelessWidget {
  final Duration? elapsedDuration;
  final ValueListenable<Duration>? elapsedDurationListenable;
  final double? altitude;
  final double distanceKm;

  const NavigationMetricsChip({
    super.key,
    this.elapsedDuration,
    this.elapsedDurationListenable,
    this.altitude,
    this.distanceKm = 0.0,
  }) : assert(
         elapsedDuration != null || elapsedDurationListenable != null,
         'Either elapsedDuration or elapsedDurationListenable must be provided',
       );

  Widget _buildDurationText(Duration duration, AppPalette colors) {
    return Text(
      _formatDuration(duration),
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.bold,
        color: colors.onSurface,
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  String _formatDistance(double km) {
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors.glassGradientColors,
                stops: const [0.0, 0.5, 1.0],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colors.glassBorderColor, width: 1.2),
            ),
            child: Row(
              children: [
                // 1. Elapsed Time
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        color: colors.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: elapsedDurationListenable != null
                            ? ValueListenableBuilder<Duration>(
                                valueListenable: elapsedDurationListenable!,
                                builder: (context, duration, _) {
                                  return _buildDurationText(duration, colors);
                                },
                              )
                            : _buildDurationText(elapsedDuration!, colors),
                      ),
                    ],
                  ),
                ),

                _buildDivider(colors),

                // 2. Jarak yang dilalui (icon kaki)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.directions_walk_rounded,
                        color: colors.primary,
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _formatDistance(distanceKm),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                _buildDivider(colors),

                // 3. Altitude
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.landscape_rounded,
                        color: colors.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          altitude != null
                              ? '${altitude!.round()} mdpl'
                              : '-- mdpl',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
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

  Widget _buildDivider(AppPalette colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Container(
        width: 1,
        height: 14,
        color: colors.outlineVariant.withValues(
          alpha: colors.isDark ? 0.6 : 0.45,
        ),
      ),
    );
  }
}

/// Kolom kontrol melayang di sebelah kanan atas chip navigasi:
/// - Bagian atas: Button Toggle Label Marker
/// - Bagian tengah: Button Compass
/// - Bagian bawah: Button Find Me
class NavigationFloatingControls extends StatelessWidget {
  final double currentRotation;
  final bool showAllLabels;
  final VoidCallback? onToggleLabelsTap;
  final VoidCallback onCompassTap;
  final VoidCallback onFindMeTap;

  const NavigationFloatingControls({
    super.key,
    required this.currentRotation,
    this.showAllLabels = false,
    this.onToggleLabelsTap,
    required this.onCompassTap,
    required this.onFindMeTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        NavigationFloatingButton(
          customChild: CompassNeedle(rotationDegrees: currentRotation),
          onTap: onCompassTap,
        ),
        const SizedBox(height: 10),

        NavigationFloatingButton(
          icon: showAllLabels ? Icons.label_outline : Icons.label_off_outlined,
          color: colors.isDark
              ? Colors.white
              : (showAllLabels ? colors.primary : colors.onSurface),
          onTap: onToggleLabelsTap ?? () {},
        ),
        const SizedBox(height: 10),

        NavigationFloatingButton(
          icon: Icons.my_location_rounded,
          color: colors.isDark ? Colors.white : colors.primary,
          onTap: onFindMeTap,
        ),
      ],
    );
  }
}
