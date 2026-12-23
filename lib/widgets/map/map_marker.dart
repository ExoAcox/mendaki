import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:mendaki/models/waypoint.dart';

class NavigationSummitMarkerWidget extends StatelessWidget {
  static const double labeledWidth = 280.0;
  static const double labeledHeight = 54.0;
  static final Alignment labeledAlignment = Marker.computePixelAlignment(
    width: labeledWidth,
    height: labeledHeight,
    left: 140.0,
    top: 38.0,
  );

  static const double markerWidth = labeledWidth;
  static const double markerHeight = labeledHeight;
  static final Alignment markerAlignment = labeledAlignment;

  static const double unselectedSize = 28.0;
  static const Alignment unselectedAlignment = Alignment.center;

  final Waypoint waypoint;
  final bool isSelected;
  final bool showLabel;
  final bool hideLabel;

  const NavigationSummitMarkerWidget({
    super.key,
    required this.waypoint,
    this.isSelected = false,
    this.showLabel = false,
    this.hideLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = waypoint.name;
    const summitColor = Color(0xFFBA1A1A);

    final isFocused = isSelected || showLabel;
    final pinSize = isFocused ? 24.0 : 20.0;
    final iconSize = isFocused ? 13.0 : 10.0;

    final pinWidget = Container(
      width: pinSize,
      height: pinSize,
      decoration: BoxDecoration(
        color: summitColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: isFocused ? 4 : 3,
            offset: Offset(0, isFocused ? 2 : 1),
          ),
        ],
      ),
      child: Center(
        child: Icon(Icons.flag_rounded, color: Colors.white, size: iconSize),
      ),
    );

    // Default label tidak muncul; hanya muncul saat di-klik (isSelected == true) atau showLabel == true
    if (!isFocused || hideLabel) {
      return Center(child: pinWidget);
    }

    return SizedBox(
      width: labeledWidth,
      height: labeledHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: summitColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          pinWidget,
          SizedBox(height: isSelected ? 4 : 6),
        ],
      ),
    );
  }
}

class NavigationBasecampMarkerWidget extends StatelessWidget {
  static const double markerWidth = 280.0;
  static const double markerHeight = 54.0;
  static final Alignment markerAlignment = Marker.computePixelAlignment(
    width: markerWidth,
    height: markerHeight,
    left: 140.0,
    top: 38.0,
  );

  static const double unselectedSize = 28.0;
  static const Alignment unselectedAlignment = Alignment.center;

  final Waypoint waypoint;
  final bool isSelected;
  final bool hideLabel;

  const NavigationBasecampMarkerWidget({
    super.key,
    required this.waypoint,
    this.isSelected = false,
    this.hideLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final cleanName = waypoint.name
        .replaceAll('BASECAMP', 'BC')
        .replaceAll('Basecamp', 'BC')
        .trim();
    final label = cleanName.isNotEmpty ? cleanName : waypoint.name;
    const basecampColor = Color(0xFF1565C0);

    final pinSize = isSelected ? 24.0 : 20.0;
    final iconSize = isSelected ? 13.0 : 10.0;

    final pinWidget = Container(
      width: pinSize,
      height: pinSize,
      decoration: BoxDecoration(
        color: basecampColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: isSelected ? 4 : 3,
            offset: Offset(0, isSelected ? 2 : 1),
          ),
        ],
      ),
      child: Center(
        child: Icon(Icons.cottage_rounded, color: Colors.white, size: iconSize),
      ),
    );

    if (hideLabel) {
      return Center(child: pinWidget);
    }

    // Label Basecamp selalu muncul dan tidak bisa di-hide
    return SizedBox(
      width: markerWidth,
      height: markerHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSelected ? 6 : 5,
              vertical: isSelected ? 2 : 1.5,
            ),
            decoration: BoxDecoration(
              color: basecampColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: Colors.white,
                fontSize: isSelected ? 9.5 : 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          pinWidget,
          SizedBox(height: isSelected ? 4 : 6),
        ],
      ),
    );
  }
}

class TentIcon extends StatelessWidget {
  final double size;
  final Color color;

  const TentIcon({super.key, this.size = 14, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _TentPainter(color: color),
    );
  }
}

class _TentPainter extends CustomPainter {
  final Color color;

  const _TentPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.09).clamp(1.1, 2.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Solid filled tent body with transparent entrance cutout (Material Symbols: camping FILL=1)
    final tentPath = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(w * 0.50, h * 0.25)
      ..lineTo(w * 0.13, h * 0.84)
      ..lineTo(w * 0.87, h * 0.84)
      ..close()
      ..moveTo(w * 0.50, h * 0.50)
      ..lineTo(w * 0.35, h * 0.84)
      ..lineTo(w * 0.65, h * 0.84)
      ..close();
    canvas.drawPath(tentPath, fillPaint);

    // Ground baseline
    canvas.drawLine(
      Offset(w * 0.08, h * 0.84),
      Offset(w * 0.92, h * 0.84),
      strokePaint,
    );

    // Crossed poles extending past the apex
    canvas.drawLine(
      Offset(w * 0.13, h * 0.84),
      Offset(w * 0.58, h * 0.13),
      strokePaint,
    );
    canvas.drawLine(
      Offset(w * 0.87, h * 0.84),
      Offset(w * 0.42, h * 0.13),
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TentPainter oldDelegate) =>
      oldDelegate.color != color;
}

class NavigationCampMarkerWidget extends StatelessWidget {
  static const double labeledWidth = 280.0;
  static const double labeledHeight = 54.0;
  static final Alignment labeledAlignment = Marker.computePixelAlignment(
    width: labeledWidth,
    height: labeledHeight,
    left: 140.0,
    top: 38.0,
  );

  static const double unselectedSize = 28.0;
  static const Alignment unselectedAlignment = Alignment.center;

  final Waypoint waypoint;
  final bool isSelected;
  final bool showLabel;
  final bool hideLabel;

  const NavigationCampMarkerWidget({
    super.key,
    required this.waypoint,
    this.isSelected = false,
    this.showLabel = true,
    this.hideLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    const campColor = Color(0xFF2E7D32);

    final isFocused = isSelected || showLabel;
    final pinSize = isFocused ? 24.0 : 20.0;
    final iconSize = isFocused ? 13.0 : 9.0;

    final pinWidget = Container(
      width: pinSize,
      height: pinSize,
      decoration: BoxDecoration(
        color: campColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: isFocused ? 4 : 3,
            offset: Offset(0, isFocused ? 2 : 1),
          ),
        ],
      ),
      child: Center(
        child: TentIcon(size: iconSize, color: Colors.white),
      ),
    );

    // Default label tidak muncul; hanya muncul saat di-klik (isSelected == true) atau showLabel == true
    if (!isFocused || hideLabel) {
      return Center(child: pinWidget);
    }

    final label = waypoint.name.trim();

    return SizedBox(
      width: labeledWidth,
      height: labeledHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: campColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          pinWidget,
          SizedBox(height: isSelected ? 4 : 6),
        ],
      ),
    );
  }
}

class SkullIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color eyeColor;

  const SkullIcon({
    super.key,
    this.size = 13,
    this.color = Colors.white,
    this.eyeColor = const Color(0xFF1E1E1E),
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SkullPainter(color: color, eyeColor: eyeColor),
    );
  }
}

class _SkullPainter extends CustomPainter {
  final Color color;
  final Color eyeColor;

  const _SkullPainter({required this.color, required this.eyeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final skullPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // 1. Skull cranium & jaw contour
    final skullPath = Path()
      ..moveTo(w * 0.28, h * 0.90)
      ..lineTo(w * 0.72, h * 0.90)
      ..lineTo(w * 0.72, h * 0.64)
      ..cubicTo(w * 0.96, h * 0.54, w * 0.96, h * 0.08, w * 0.50, h * 0.08)
      ..cubicTo(w * 0.04, h * 0.08, w * 0.04, h * 0.54, w * 0.28, h * 0.64)
      ..close();

    canvas.drawPath(skullPath, skullPaint);

    // 2. Eye sockets
    final cutoutPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.35, h * 0.44),
        width: w * 0.22,
        height: w * 0.26,
      ),
      cutoutPaint,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.65, h * 0.44),
        width: w * 0.22,
        height: w * 0.26,
      ),
      cutoutPaint,
    );

    // 3. Nasal aperture
    final nosePath = Path()
      ..moveTo(w * 0.50, h * 0.54)
      ..lineTo(w * 0.43, h * 0.65)
      ..lineTo(w * 0.57, h * 0.65)
      ..close();
    canvas.drawPath(nosePath, cutoutPaint);

    // 4. Teeth vertical dividers on jaw
    final teethPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.07).clamp(0.8, 1.5);

    canvas.drawLine(
      Offset(w * 0.43, h * 0.76),
      Offset(w * 0.43, h * 0.90),
      teethPaint,
    );
    canvas.drawLine(
      Offset(w * 0.57, h * 0.76),
      Offset(w * 0.57, h * 0.90),
      teethPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SkullPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.eyeColor != eyeColor;
}

class NavigationDangerMarkerWidget extends StatelessWidget {
  static const double labeledWidth = 280.0;
  static const double labeledHeight = 54.0;
  static final Alignment labeledAlignment = Marker.computePixelAlignment(
    width: labeledWidth,
    height: labeledHeight,
    left: 140.0,
    top: 38.0,
  );

  static const double markerWidth = labeledWidth;
  static const double markerHeight = labeledHeight;
  static final Alignment markerAlignment = labeledAlignment;

  static const double unselectedSize = 28.0;
  static const Alignment unselectedAlignment = Alignment.center;

  final Waypoint waypoint;
  final bool isSelected;
  final bool showLabel;
  final bool hideLabel;
  final bool useSkull;

  const NavigationDangerMarkerWidget({
    super.key,
    required this.waypoint,
    this.isSelected = false,
    this.showLabel = false,
    this.hideLabel = false,
    this.useSkull = true,
  });

  @override
  Widget build(BuildContext context) {
    final label = waypoint.name;
    const dangerColor = Color(0xFF1E1E1E);

    // Default (unselected & no label): ukuran sama seperti marker biasa (16x16)
    if (!isSelected && !showLabel) {
      return Center(
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: dangerColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Center(
            child: useSkull
                ? const SkullIcon(
                    size: 10,
                    color: Colors.white,
                    eyeColor: dangerColor,
                  )
                : const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 8.5,
                  ),
          ),
        ),
      );
    }

    // Saat di-klik (isSelected / showLabel): baru membesar (pin 24x24 + icon + label banner)
    final iconWidget = useSkull
        ? const SkullIcon(size: 13, color: Colors.white, eyeColor: dangerColor)
        : const Icon(Icons.close_rounded, color: Colors.white, size: 14);

    final pinWidget = Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: dangerColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(child: iconWidget),
    );

    if (hideLabel) {
      return Center(child: pinWidget);
    }

    return SizedBox(
      width: labeledWidth,
      height: labeledHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: dangerColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          pinWidget,
          SizedBox(height: isSelected ? 4 : 6),
        ],
      ),
    );
  }
}

class NavigationRegularWaypointMarkerWidget extends StatelessWidget {
  static const double unselectedSize = 28.0;
  static const Alignment unselectedAlignment = Alignment.center;

  static const double labeledWidth = 280.0;
  static const double labeledHeight = 54.0;
  static final Alignment labeledAlignment = Marker.computePixelAlignment(
    width: labeledWidth,
    height: labeledHeight,
    left: 140.0,
    top: 38.0,
  );

  final Waypoint waypoint;
  final bool isSelected;
  final bool showLabel;
  final bool hideLabel;

  const NavigationRegularWaypointMarkerWidget({
    super.key,
    required this.waypoint,
    this.isSelected = false,
    this.showLabel = false,
    this.hideLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    const regularColor = Color(0xFF0F5238);

    if (isSelected || showLabel) {
      final enlargedPin = Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: regularColor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
      if (hideLabel) {
        return Center(child: enlargedPin);
      }
      return SizedBox(
        width: labeledWidth,
        height: labeledHeight,
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: regularColor.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                waypoint.name.trim(),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 3),
            enlargedPin,
            const SizedBox(height: 6),
          ],
        ),
      );
    }

    return Center(
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: regularColor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class HelipadIcon extends StatelessWidget {
  final double size;
  final Color color;

  const HelipadIcon({super.key, this.size = 10, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _HelipadPainter(color: color),
    );
  }
}

class _HelipadPainter extends CustomPainter {
  final Color color;

  const _HelipadPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeWidth = w * 0.22;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final left = strokeWidth / 2 + w * 0.08;
    final right = w - strokeWidth / 2 - w * 0.08;
    final top = strokeWidth / 2 + h * 0.04;
    final bottom = h - strokeWidth / 2 - h * 0.04;
    final midY = h / 2;

    // Left vertical line
    canvas.drawLine(Offset(left, top), Offset(left, bottom), paint);
    // Right vertical line
    canvas.drawLine(Offset(right, top), Offset(right, bottom), paint);
    // Center horizontal crossbar
    canvas.drawLine(Offset(left, midY), Offset(right, midY), paint);
  }

  @override
  bool shouldRepaint(covariant _HelipadPainter oldDelegate) =>
      oldDelegate.color != color;
}

class NavigationHelipadMarkerWidget extends StatelessWidget {
  static const double labeledWidth = 280.0;
  static const double labeledHeight = 54.0;
  static final Alignment labeledAlignment = Marker.computePixelAlignment(
    width: labeledWidth,
    height: labeledHeight,
    left: 140.0,
    top: 38.0,
  );

  static const double unselectedSize = 28.0;
  static const Alignment unselectedAlignment = Alignment.center;

  final Waypoint waypoint;
  final bool isSelected;
  final bool showLabel;
  final bool hideLabel;

  const NavigationHelipadMarkerWidget({
    super.key,
    required this.waypoint,
    this.isSelected = false,
    this.showLabel = false,
    this.hideLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    const helipadColor = Color(0xFF1565C0);

    final isFocused = isSelected || showLabel;
    final pinSize = isFocused ? 24.0 : 20.0;
    final iconSize = isFocused ? 10.5 : 8.5;

    final pinWidget = Container(
      width: pinSize,
      height: pinSize,
      decoration: BoxDecoration(
        color: helipadColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: isFocused ? 4 : 3,
            offset: Offset(0, isFocused ? 2 : 1),
          ),
        ],
      ),
      child: Center(child: HelipadIcon(size: iconSize)),
    );

    // Default label tidak muncul; hanya muncul saat di-klik (isSelected == true) atau showLabel == true
    if (!isFocused || hideLabel) {
      return Center(child: pinWidget);
    }

    final label = waypoint.name.trim();

    return SizedBox(
      width: labeledWidth,
      height: labeledHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: helipadColor.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          pinWidget,
          SizedBox(height: isSelected ? 4 : 6),
        ],
      ),
    );
  }
}

/// Helper function to build a [Marker] for any waypoint with pixel-perfect alignment.
///
/// Ensures the pin/dot icon's center is precisely placed on [waypoint.latitude, waypoint.longitude],
/// both with and without labels, avoiding jumpy displacement or anchor drift.
Marker buildWaypointMapMarker({
  required Waypoint waypoint,
  required bool isSelected,
  required bool isSummit,
  required bool isBasecamp,
  required bool isCamp,
  bool isDanger = false,
  bool isHelipad = false,
  bool showCampLabel = false,
  bool showSummitLabel = false,
  bool showDangerLabel = false,
  bool showHelipadLabel = false,
  bool showRegularLabel = false,
  bool rotate = false,
  bool useSkull = true,
  bool hideLabel = false,
  VoidCallback? onTap,
}) {
  final double width;
  final double height;
  final Alignment alignment;
  final Widget child;

  final bool danger = isDanger || waypoint.isDanger;
  final bool helipad = isHelipad || waypoint.isHelipad;

  if (isSummit) {
    if (!hideLabel && (isSelected || showSummitLabel)) {
      width = NavigationSummitMarkerWidget.labeledWidth;
      height = NavigationSummitMarkerWidget.labeledHeight;
      alignment = NavigationSummitMarkerWidget.labeledAlignment;
      child = NavigationSummitMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: true,
      );
    } else {
      width = NavigationSummitMarkerWidget.unselectedSize;
      height = NavigationSummitMarkerWidget.unselectedSize;
      alignment = NavigationSummitMarkerWidget.unselectedAlignment;
      child = NavigationSummitMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: showSummitLabel,
        hideLabel: hideLabel,
      );
    }
  } else if (isBasecamp) {
    if (hideLabel) {
      width = NavigationBasecampMarkerWidget.unselectedSize;
      height = NavigationBasecampMarkerWidget.unselectedSize;
      alignment = NavigationBasecampMarkerWidget.unselectedAlignment;
      child = NavigationBasecampMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        hideLabel: true,
      );
    } else {
      width = NavigationBasecampMarkerWidget.markerWidth;
      height = NavigationBasecampMarkerWidget.markerHeight;
      alignment = NavigationBasecampMarkerWidget.markerAlignment;
      child = NavigationBasecampMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
      );
    }
  } else if (danger) {
    if (!hideLabel && (isSelected || showDangerLabel)) {
      width = NavigationDangerMarkerWidget.labeledWidth;
      height = NavigationDangerMarkerWidget.labeledHeight;
      alignment = NavigationDangerMarkerWidget.labeledAlignment;
      child = NavigationDangerMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: true,
        useSkull: useSkull,
      );
    } else {
      width = NavigationDangerMarkerWidget.unselectedSize;
      height = NavigationDangerMarkerWidget.unselectedSize;
      alignment = NavigationDangerMarkerWidget.unselectedAlignment;
      child = NavigationDangerMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: showDangerLabel,
        hideLabel: hideLabel,
        useSkull: useSkull,
      );
    }
  } else if (helipad) {
    if (!hideLabel && (isSelected || showHelipadLabel)) {
      width = NavigationHelipadMarkerWidget.labeledWidth;
      height = NavigationHelipadMarkerWidget.labeledHeight;
      alignment = NavigationHelipadMarkerWidget.labeledAlignment;
      child = NavigationHelipadMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: true,
      );
    } else {
      width = NavigationHelipadMarkerWidget.unselectedSize;
      height = NavigationHelipadMarkerWidget.unselectedSize;
      alignment = NavigationHelipadMarkerWidget.unselectedAlignment;
      child = NavigationHelipadMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: showHelipadLabel,
        hideLabel: hideLabel,
      );
    }
  } else if (isCamp) {
    if (!hideLabel && (isSelected || showCampLabel)) {
      width = NavigationCampMarkerWidget.labeledWidth;
      height = NavigationCampMarkerWidget.labeledHeight;
      alignment = NavigationCampMarkerWidget.labeledAlignment;
      child = NavigationCampMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: true,
      );
    } else {
      width = NavigationCampMarkerWidget.unselectedSize;
      height = NavigationCampMarkerWidget.unselectedSize;
      alignment = NavigationCampMarkerWidget.unselectedAlignment;
      child = NavigationCampMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: showCampLabel,
        hideLabel: hideLabel,
      );
    }
  } else {
    if (!hideLabel && (isSelected || showRegularLabel)) {
      width = NavigationRegularWaypointMarkerWidget.labeledWidth;
      height = NavigationRegularWaypointMarkerWidget.labeledHeight;
      alignment = NavigationRegularWaypointMarkerWidget.labeledAlignment;
      child = NavigationRegularWaypointMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: showRegularLabel,
      );
    } else {
      width = NavigationRegularWaypointMarkerWidget.unselectedSize;
      height = NavigationRegularWaypointMarkerWidget.unselectedSize;
      alignment = NavigationRegularWaypointMarkerWidget.unselectedAlignment;
      child = NavigationRegularWaypointMarkerWidget(
        waypoint: waypoint,
        isSelected: isSelected,
        showLabel: showRegularLabel,
        hideLabel: hideLabel,
      );
    }
  }

  return Marker(
    key: ValueKey(
      'wpt_${waypoint.latitude}_${waypoint.longitude}_${waypoint.name}',
    ),
    point: LatLng(waypoint.latitude, waypoint.longitude),
    width: width,
    height: height,
    alignment: alignment,
    rotate: rotate,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    ),
  );
}

/// Membangun [Marker] khusus label waypoint agar dapat dirender di layer teratas
/// di atas seluruh pin marker. Mengembalikan `null` jika label tidak ditampilkan.
Marker? buildWaypointLabelMarker({
  required Waypoint waypoint,
  required bool isSelected,
  required bool isSummit,
  required bool isBasecamp,
  required bool isCamp,
  bool isDanger = false,
  bool isHelipad = false,
  bool showCampLabel = false,
  bool showSummitLabel = false,
  bool showDangerLabel = false,
  bool showHelipadLabel = false,
  bool showRegularLabel = false,
  bool rotate = false,
  VoidCallback? onTap,
}) {
  final bool danger = isDanger || waypoint.isDanger;
  final bool helipad = isHelipad || waypoint.isHelipad;
  final bool isRegular =
      !isSummit && !isBasecamp && !danger && !helipad && !isCamp;

  final bool shouldShow =
      isBasecamp ||
      isSelected ||
      (isSummit && showSummitLabel) ||
      (danger && showDangerLabel) ||
      (helipad && showHelipadLabel) ||
      (isCamp && showCampLabel) ||
      (isRegular && showRegularLabel);

  if (!shouldShow) return null;

  final String label;
  final Color color;
  if (isSummit) {
    label = waypoint.name;
    color = const Color(0xFFBA1A1A);
  } else if (isBasecamp) {
    final cleanName = waypoint.name
        .replaceAll('BASECAMP', 'BC')
        .replaceAll('Basecamp', 'BC')
        .trim();
    label = cleanName.isNotEmpty ? cleanName : waypoint.name;
    color = const Color(0xFF1565C0);
  } else if (danger) {
    label = waypoint.name;
    color = const Color(0xFF1E1E1E);
  } else if (helipad) {
    label = waypoint.name.trim();
    color = const Color(0xFF1565C0);
  } else if (isCamp) {
    label = waypoint.name.trim();
    color = const Color(0xFF2E7D32);
  } else {
    label = waypoint.name.trim();
    color = const Color(0xFF0F5238);
  }

  final isCompactBasecamp = isBasecamp && !isSelected;
  final fontSize = isCompactBasecamp ? 8.0 : 9.5;
  final horizontalPad = isCompactBasecamp ? 5.0 : 6.0;
  final verticalPad = isCompactBasecamp ? 1.5 : 2.0;
  final pinSize = isCompactBasecamp || isRegular ? 20.0 : 24.0;
  final bottomSpace = isCompactBasecamp || isRegular ? 6.0 : 4.0;
  final labelGap = isRegular ? 3.0 : 2.0;

  return Marker(
    key: ValueKey(
      'wpt_label_${waypoint.latitude}_${waypoint.longitude}_${waypoint.name}',
    ),
    point: LatLng(waypoint.latitude, waypoint.longitude),
    width: NavigationSummitMarkerWidget.labeledWidth,
    height: NavigationSummitMarkerWidget.labeledHeight,
    alignment: NavigationSummitMarkerWidget.labeledAlignment,
    rotate: rotate,
    child: SizedBox(
      width: NavigationSummitMarkerWidget.labeledWidth,
      height: NavigationSummitMarkerWidget.labeledHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPad,
                vertical: verticalPad,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  height: 1.1,
                ),
              ),
            ),
          ),
          SizedBox(height: labelGap),
          SizedBox(width: pinSize, height: pinSize),
          SizedBox(height: bottomSpace),
        ],
      ),
    ),
  );
}

class NavigationCalloutBubbleWidget extends StatelessWidget {
  final String text;

  const NavigationCalloutBubbleWidget({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF111C2D),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF89EDBA), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              height: 1.1,
            ),
          ),
        ),
        const Icon(Icons.arrow_drop_down, color: Color(0xFF111C2D), size: 10),
      ],
    );
  }
}

class NavigationUserMarker extends StatelessWidget {
  final Animation<double> pulseAnimation;
  final double? heading;

  const NavigationUserMarker({
    super.key,
    required this.pulseAnimation,
    this.heading,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 24 * pulseAnimation.value,
              height: 24 * pulseAnimation.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFF8162).withValues(
                  alpha: (1.8 - pulseAnimation.value).clamp(0.0, 0.45),
                ),
              ),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            Transform.rotate(
              angle: heading != null ? (heading! * math.pi / 180) : 0.0,
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFA33D23),
                ),
                child: const Icon(
                  Icons.navigation_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class CompassNeedle extends StatelessWidget {
  final double rotationDegrees;

  const CompassNeedle({super.key, required this.rotationDegrees});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardinalColor = isDark ? Colors.white : const Color(0xFF616161);

    return Transform.rotate(
      angle: rotationDegrees * (math.pi / 180.0),
      child: SizedBox(
        width: 32,
        height: 32,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // North (N) - Merah
            Positioned(
              top: 0,
              child: Text(
                'N',
                style: TextStyle(
                  fontSize: 6.5,
                  fontWeight: FontWeight.w900,
                  color: isDark
                      ? const Color(0xFFFF5252)
                      : const Color(0xFFBA1A1A),
                  height: 1.0,
                ),
              ),
            ),
            // South (S)
            Positioned(
              bottom: 0,
              child: Text(
                'S',
                style: TextStyle(
                  fontSize: 6.5,
                  fontWeight: FontWeight.w800,
                  color: cardinalColor,
                  height: 1.0,
                ),
              ),
            ),
            // West (W) - di-rotate menghadap keluar
            Positioned(
              left: 0.5,
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  'W',
                  style: TextStyle(
                    fontSize: 6.5,
                    fontWeight: FontWeight.w800,
                    color: cardinalColor,
                    height: 1.0,
                  ),
                ),
              ),
            ),
            // East (E) - di-rotate menghadap keluar
            Positioned(
              right: 0.5,
              child: RotatedBox(
                quarterTurns: 1,
                child: Text(
                  'E',
                  style: TextStyle(
                    fontSize: 6.5,
                    fontWeight: FontWeight.w800,
                    color: cardinalColor,
                    height: 1.0,
                  ),
                ),
              ),
            ),
            CustomPaint(
              size: const Size(10, 18),
              painter: _CompassNeedlePainter(),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompassNeedlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double midX = size.width / 2;
    final double midY = size.height / 2;

    // North Needle (Red)
    final northPaint = Paint()
      ..color = const Color(0xFFBA1A1A)
      ..style = PaintingStyle.fill;
    final northPath = Path()
      ..moveTo(midX, 2.0)
      ..lineTo(midX + 3.8, midY)
      ..lineTo(midX, midY - 0.8)
      ..close();
    canvas.drawPath(northPath, northPaint);

    final northLightPaint = Paint()
      ..color = const Color(0xFFFF5252)
      ..style = PaintingStyle.fill;
    final northPathLeft = Path()
      ..moveTo(midX, 2.0)
      ..lineTo(midX - 3.8, midY)
      ..lineTo(midX, midY - 0.8)
      ..close();
    canvas.drawPath(northPathLeft, northLightPaint);

    // South Needle (Grey / Silver)
    final southPaint = Paint()
      ..color = const Color(0xFF757575)
      ..style = PaintingStyle.fill;
    final southPath = Path()
      ..moveTo(midX, size.height - 2.0)
      ..lineTo(midX + 3.8, midY)
      ..lineTo(midX, midY + 0.8)
      ..close();
    canvas.drawPath(southPath, southPaint);

    final southLightPaint = Paint()
      ..color = const Color(0xFFBDBDBD)
      ..style = PaintingStyle.fill;
    final southPathLeft = Path()
      ..moveTo(midX, size.height - 2.0)
      ..lineTo(midX - 3.8, midY)
      ..lineTo(midX, midY + 0.8)
      ..close();
    canvas.drawPath(southPathLeft, southLightPaint);

    // Center pivot
    final pivotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(midX, midY), 2.0, pivotPaint);

    final pivotBorder = Paint()
      ..color = const Color(0xFF424242)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(Offset(midX, midY), 2.0, pivotBorder);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
