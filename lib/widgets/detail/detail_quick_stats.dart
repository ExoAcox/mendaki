import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';

class DetailQuickStats extends StatelessWidget {
  final Mountain mountain;

  const DetailQuickStats({super.key, required this.mountain});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    // Calculate average distance
    double avgDist = 0;
    if (mountain.routes.isNotEmpty) {
      final total = mountain.routes.fold<double>(
        0.0,
        (sum, t) => sum + t.distanceKm,
      );
      avgDist = total / mountain.routes.length;
    }

    // Calculate average elevation gain from routes
    int avgElevGain = 0;
    if (mountain.routes.isNotEmpty) {
      final validRoutes = mountain.routes
          .where((r) => r.elevationGainMeters > 0)
          .toList();
      if (validRoutes.isNotEmpty) {
        final totalGain = validRoutes.fold<int>(
          0,
          (sum, r) => sum + r.elevationGainMeters,
        );
        avgElevGain =
            mountain.elevation - (totalGain / validRoutes.length).round();
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: colors.isDark
            ? Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.6),
                width: 0.8,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: colors.cardShadowColor,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            colors,
            label: 'Jarak Rata-rata',
            value: avgDist > 0 ? avgDist.toStringAsFixed(1) : '-',
            unit: 'km',
            valueColor: colors.primary,
          ),
          _buildDivider(colors),
          _buildStatItem(
            colors,
            label: 'Elevasi Gain',
            value: avgElevGain > 0 ? '+$avgElevGain' : '-',
            unit: 'meter',
            valueColor: colors.primary,
          ),
          _buildDivider(colors),
          _buildStatItem(
            colors,
            label: 'Estimasi Waktu',
            value: mountain.estimatedTime.replaceFirst(" Jam", ""),
            unit: 'jam',
            valueColor: colors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    AppPalette colors, {
    required String label,
    required String value,
    required String unit,
    required Color valueColor,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: valueColor,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            unit,
            style: TextStyle(
              fontSize: 10,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(AppPalette colors) {
    return Container(
      width: 1,
      height: 32,
      color: colors.outlineVariant.withValues(alpha: 0.45),
    );
  }
}
