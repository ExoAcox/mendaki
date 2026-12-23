import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/route.dart';

class DetailElevationProfile extends StatelessWidget {
  final HikingRoute route;
  final int peakElevation;

  const DetailElevationProfile({
    super.key,
    required this.route,
    required this.peakElevation,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // Elevasi basecamp dari API dan elevasi gain ke puncak
    final basecampElevation = route.basecampElevation;
    final elevationGain = peakElevation > basecampElevation
        ? peakElevation - basecampElevation
        : 0;

    final pos2Elevation =
        basecampElevation + (elevationGain * 0.35).round();
    final pos3Elevation =
        basecampElevation + (elevationGain * 0.75).round();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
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
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profil Elevasi Jalur ${route.name}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kontur ketinggian & pos pendakian',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Total Tanjakan',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '+$elevationGain m',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Elevation Chart Visual
            Container(
              height: 150,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: CustomPaint(
                painter: _ElevationChartPainter(
                  accentColor: colors.primary,
                  gridColor: colors.outlineVariant.withValues(alpha: 0.4),
                  markerBgColor: colors.surfaceContainerLowest,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Waypoint Elevation Labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildWaypointLabel(
                  colors,
                  'Basecamp',
                  '${basecampElevation}m',
                  colors.onSurface,
                ),
                _buildWaypointLabel(
                  colors,
                  route.hasWater ? 'Pos Air' : 'Pos 2',
                  '${pos2Elevation}m',
                  const Color(0xFF0288D1),
                ),
                _buildWaypointLabel(
                  colors,
                  'Pos Camp',
                  '${pos3Elevation}m',
                  colors.primary,
                ),
                _buildWaypointLabel(
                  colors,
                  'Puncak',
                  '${peakElevation}m',
                  colors.error,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaypointLabel(
    AppPalette colors,
    String name,
    String elevation,
    Color color,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          name,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          elevation,
          style: TextStyle(
            fontSize: 10,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ElevationChartPainter extends CustomPainter {
  final Color accentColor;
  final Color gridColor;
  final Color markerBgColor;

  _ElevationChartPainter({
    required this.accentColor,
    required this.gridColor,
    required this.markerBgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Draw dashed horizontal grid lines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (double y = h * 0.25; y < h; y += h * 0.35) {
      _drawDashedLine(canvas, Offset(0, y), Offset(w, y), gridPaint);
    }

    // Path points
    final p0 = Offset(0, h * 0.88);
    final p1 = Offset(w * 0.28, h * 0.72);
    final p2 = Offset(w * 0.62, h * 0.40);
    final p3 = Offset(w * 0.96, h * 0.12);

    final linePath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(w * 0.12, h * 0.84, w * 0.18, h * 0.78, p1.dx, p1.dy)
      ..cubicTo(w * 0.40, h * 0.60, w * 0.50, h * 0.48, p2.dx, p2.dy)
      ..cubicTo(w * 0.75, h * 0.30, w * 0.86, h * 0.18, p3.dx, p3.dy);

    // Gradient fill below the line
    final fillPath = Path.from(linePath)
      ..lineTo(p3.dx, h)
      ..lineTo(0, h)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.38),
          accentColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // Main Stroke line
    final linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(linePath, linePaint);

    // Draw Waypoint Markers
    _drawMarker(canvas, p0, markerBgColor, accentColor, 4.5);
    _drawMarker(canvas, p1, const Color(0xFF0288D1), markerBgColor, 4.0);
    _drawMarker(canvas, p2, accentColor, markerBgColor, 4.5);
    _drawMarker(canvas, p3, const Color(0xFFBA1A1A), markerBgColor, 5.5);
  }

  void _drawMarker(Canvas canvas, Offset center, Color fillColor, Color strokeColor, double radius) {
    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final stroke = Paint()
      ..color = strokeColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, fill);
    canvas.drawCircle(center, radius, stroke);
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    double currentX = start.dx;
    while (currentX < end.dx) {
      canvas.drawLine(
        Offset(currentX, start.dy),
        Offset((currentX + dashWidth).clamp(0, end.dx), start.dy),
        paint,
      );
      currentX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _ElevationChartPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.markerBgColor != markerBgColor;
}
