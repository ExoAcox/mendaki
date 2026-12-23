import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';

/// Badge atribusi ringkas untuk lisensi peta 2D (OpenTopoMap & OpenStreetMap)
/// dan mode 3D (Esri World Imagery & AWS/Mapzen Terrain Tiles).
/// Menampilkan teks ringkas legal di layar dan menampilkan detail lengkap saat diklik.
class MapAttributionBadge extends StatelessWidget {
  final bool is3dMode;

  const MapAttributionBadge({super.key, this.is3dMode = false});

  /// Menampilkan dialog atribusi lisensi resmi lengkap
  static void showMapLicenseDialog(
    BuildContext context, {
    bool is3dMode = false,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B2421),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Color(0xFF89EDBA), size: 20),
            SizedBox(width: 8),
            Text(
              'Lisensi Peta',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: is3dMode
              ? const [
                  Text(
                    'Satellite Imagery:\n© Esri, Maxar, Earthstar Geographics, and the GIS User Community',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Terrain Elevation (DEM):\n© Mapzen / AWS Open Data Terrain Tiles',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    '3D Map Engine:\nMapLibre GL JS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ]
              : const [
                  Text(
                    'Map Data: \n© OpenStreetMap contributors, SRTM',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Map Style: \n© OpenTopoMap (CC-BY-SA)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Tutup',
              style: TextStyle(
                color: Color(0xFF89EDBA),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: colors.isDark ? 0.30 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: colors.isDark ? 0.18 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => showMapLicenseDialog(context, is3dMode: is3dMode),
              splashColor: colors.primary.withValues(alpha: 0.12),
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors.glassGradientColors,
                    stops: const [0.0, 0.5, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: colors.glassBorderColor,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  is3dMode ? '© Esri • Mapzen' : '© OpenTopoMap',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
