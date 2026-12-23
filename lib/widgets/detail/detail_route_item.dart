import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/route.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailRouteItem extends StatelessWidget {
  final List<HikingRoute> routes;
  final int? peakElevation;

  const DetailRouteItem({super.key, required this.routes, this.peakElevation});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (routes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${routes.length} Jalur Pendakian',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Column of Route Cards
          Column(
            children: [
              for (int i = 0; i < routes.length; i++) ...[
                _buildRouteCard(context: context, route: routes[i]),
                if (i < routes.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard({
    required BuildContext context,
    required HikingRoute route,
  }) {
    final colors = context.appColors;
    final gain =
        peakElevation != null && peakElevation! > route.basecampElevation
        ? peakElevation! - route.basecampElevation
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.isDark
                ? Colors.black.withValues(alpha: 0.25)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Route Name & City
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.route_rounded,
                  color: colors.primary,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jalur ${route.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                    if (route.city != null && route.city!.isNotEmpty) ...[
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 11,
                            color: colors.outline,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              route.city!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 1: Elevasi Basecamp & Elevasi Gain
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  colors,
                  icon: Icons.terrain_rounded,
                  iconColor: colors.secondary,
                  label: 'Elevasi Awal',
                  value: '${route.basecampElevation} mdpl',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricItem(
                  colors,
                  icon: Icons.trending_up_rounded,
                  iconColor: colors.primary,
                  label: 'Elevasi Gain',
                  value: gain != null ? '+$gain m' : '-',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Row 2: Estimasi Jarak & Estimasi Waktu
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  colors,
                  icon: Icons.straighten_rounded,
                  iconColor: colors.primary,
                  label: 'Estimasi Jarak',
                  value:
                      '${route.distanceKm.toStringAsFixed(route.distanceKm.truncateToDouble() == route.distanceKm ? 0 : 1)} km',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricItem(
                  colors,
                  icon: Icons.schedule_rounded,
                  iconColor: colors.primary,
                  label: 'Estimasi Waktu',
                  value: route.estimatedDuration.isNotEmpty
                      ? route.estimatedDuration
                      : '-',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Row 3: Tingkat Kesulitan & Sumber Air
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  colors,
                  icon: Icons.water_drop_rounded,
                  iconColor: const Color(0xFF0288D1),
                  label: 'Sumber Air',
                  value: route.hasWater ? 'Tersedia' : 'Tidak Tersedia',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricItem(
                  colors,
                  icon: Icons.speed_rounded,
                  iconColor: colors.secondary,
                  label: 'Tingkat Kesulitan',
                  value: route.difficultyText,
                ),
              ),
            ],
          ),

          if (route.igLinks.isNotEmpty ||
              (route.locationLink != null &&
                  route.locationLink!.isNotEmpty)) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...route.igLinks.map((ig) => _buildInstagramChip(context, ig)),
                if (route.locationLink != null &&
                    route.locationLink!.isNotEmpty)
                  _buildLocationChip(context, route.locationLink!),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openLocation(BuildContext context, String rawLink) async {
    final uri = Uri.tryParse(rawLink.trim());
    if (uri == null) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Link lokasi tidak valid');
      }
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppSnackBar.showError(context, 'Tidak dapat membuka lokasi');
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Tidak dapat membuka lokasi');
      }
    }
  }

  Widget _buildLocationChip(BuildContext context, String rawLink) {
    final colors = context.appColors;

    return Material(
      color: colors.primary.withValues(alpha: colors.isDark ? 0.14 : 0.06),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => _openLocation(context, rawLink),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset(
                  'assets/gmaps_logo.png',
                  width: 15,
                  height: 15,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Google Maps',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_outward_rounded,
                size: 13,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openInstagram(BuildContext context, String rawLink) async {
    final clean = rawLink.trim().replaceFirst(RegExp(r'^@'), '');
    final urlString = clean.startsWith('http')
        ? clean
        : 'https://www.instagram.com/$clean/';
    final uri = Uri.parse(urlString);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppSnackBar.showError(context, 'Tidak dapat membuka akun Instagram');
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Tidak dapat membuka akun Instagram');
      }
    }
  }

  Widget _buildInstagramChip(BuildContext context, String rawLink) {
    final colors = context.appColors;
    final clean = rawLink.trim().replaceFirst(RegExp(r'^@'), '');
    final displayHandle = clean.startsWith('http')
        ? (Uri.tryParse(
                clean,
              )?.pathSegments.where((s) => s.isNotEmpty).firstOrNull ??
              clean)
        : clean;

    return Material(
      color: colors.primary.withValues(alpha: colors.isDark ? 0.14 : 0.06),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => _openInstagram(context, rawLink),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset(
                  'assets/instagram_logo.png',
                  width: 15,
                  height: 15,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '@$displayHandle',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_outward_rounded,
                size: 13,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricItem(
    AppPalette colors, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
