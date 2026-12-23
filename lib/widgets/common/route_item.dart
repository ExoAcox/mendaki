import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/route.dart';

class RouteItem extends StatelessWidget {
  final HikingRoute track;

  const RouteItem({super.key, required this.track});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.hiking_rounded,
                size: 15,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                track.name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              if (track.city != null && track.city!.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  '(${track.city})',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (track.hasWater) ...[
                const SizedBox(width: 6),
                const Text('💧', style: TextStyle(fontSize: 11)),
              ],
            ],
          ),
          Row(
            children: [
              Text(
                '${track.distanceKm.toInt()} km • Start ${track.startElevation} mdpl',
                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
