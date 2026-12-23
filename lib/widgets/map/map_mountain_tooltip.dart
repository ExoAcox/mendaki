import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mendaki/core/services/image_cache_manager.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';

class MapMountainNameTooltip extends StatelessWidget {
  final Mountain mountain;
  final VoidCallback onTap;

  const MapMountainNameTooltip({
    super.key,
    required this.mountain,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.deferToChild,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
            decoration: BoxDecoration(
              color: colors.isDark
                  ? colors.surfaceContainerLowest.withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.30),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              mountain.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class MapMountainTooltip extends StatelessWidget {
  final Mountain mountain;

  const MapMountainTooltip({super.key, required this.mountain});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final cardColor = colors.isDark
        ? colors.surfaceContainerLowest
        : Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 88, maxWidth: 170),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.isDark ? colors.glassBorderColor : Colors.white,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: colors.isDark ? 0.35 : 0.1,
                ),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: double.infinity,
                    height: 80,
                    child:
                        mountain.imageUrl != null &&
                            mountain.imageUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: mountain.imageUrl!,
                            cacheManager: MountainImageCacheManager.instance,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) => _buildFallback(colors),
                          )
                        : _buildFallback(colors),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    mountain.name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        CustomPaint(
          size: const Size(14, 7),
          painter: _TooltipArrowPainter(
            color: cardColor.withValues(alpha: 0.94),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildFallback(AppPalette colors) {
    return Container(
      color: colors.primary.withValues(alpha: 0.12),
      child: Icon(Icons.terrain_rounded, size: 24, color: colors.primary),
    );
  }
}

class _TooltipArrowPainter extends CustomPainter {
  final Color color;

  _TooltipArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TooltipArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}
