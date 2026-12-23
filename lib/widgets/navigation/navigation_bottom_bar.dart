import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';

class NavigationBottomBar extends StatelessWidget {
  final Duration elapsedDuration;
  final double? altitude;
  final VoidCallback onFinishTap;

  const NavigationBottomBar({
    super.key,
    required this.elapsedDuration,
    this.altitude,
    required this.onFinishTap,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Row(
      children: [
        // Time Information Widget
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: colors.isDark
                ? colors.surfaceContainerLowest.withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(24),
            border: colors.isDark
                ? Border.all(color: colors.glassBorderColor, width: 1.0)
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: colors.isDark ? 0.35 : 0.15,
                ),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.timer_outlined,
                color: colors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                _formatDuration(elapsedDuration),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              if (altitude != null) ...[
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 1,
                  height: 14,
                  color: colors.outlineVariant.withValues(alpha: 0.6),
                ),
                Icon(
                  Icons.landscape_rounded,
                  color: colors.primary,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '${altitude!.round()} mdpl',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),

        // Finish Button
        Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('finish_button'),
            onTap: onFinishTap,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flag_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Finish',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
