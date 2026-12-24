import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mendaki/core/services/offline_map_service.dart';

class NavigationMapViewport extends StatefulWidget {
  final MapController mapController;
  final LatLng initialCenter;
  final double initialZoom;
  final double initialRotation;
  final String? offlineBasePath;
  final String mountainId;
  final List<Polyline> polylines;
  final List<Marker> markers;
  final void Function(TapPosition, LatLng)? onTap;
  final void Function(MapCamera, bool)? onPositionChanged;

  const NavigationMapViewport({
    super.key,
    required this.mapController,
    required this.initialCenter,
    this.initialZoom = 14.0,
    this.initialRotation = 0.0,
    this.offlineBasePath,
    required this.mountainId,
    required this.polylines,
    required this.markers,
    this.onTap,
    this.onPositionChanged,
  });

  @override
  State<NavigationMapViewport> createState() => _NavigationMapViewportState();
}

class _NavigationMapViewportState extends State<NavigationMapViewport> {
  late LatLngBounds _cachedBounds;

  @override
  void initState() {
    super.initState();
    _cachedBounds = _calculateBounds();
  }

  @override
  void didUpdateWidget(covariant NavigationMapViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCenter != widget.initialCenter ||
        !identical(oldWidget.polylines, widget.polylines)) {
      _cachedBounds = _calculateBounds();
    }
  }

  LatLngBounds _calculateBounds() {
    // 15 km buffer ≈ 0.135 derajat
    const buffer = 0.135;
    double minLat = widget.initialCenter.latitude;
    double maxLat = widget.initialCenter.latitude;
    double minLng = widget.initialCenter.longitude;
    double maxLng = widget.initialCenter.longitude;

    for (final poly in widget.polylines) {
      for (final pt in poly.points) {
        if (pt.latitude < minLat) minLat = pt.latitude;
        if (pt.latitude > maxLat) maxLat = pt.latitude;
        if (pt.longitude < minLng) minLng = pt.longitude;
        if (pt.longitude > maxLng) maxLng = pt.longitude;
      }
    }

    return LatLngBounds(
      LatLng(minLat - buffer, minLng - buffer),
      LatLng(maxLat + buffer, maxLng + buffer),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: widget.initialCenter,
        initialZoom: widget.initialZoom,
        initialRotation: widget.initialRotation,
        minZoom: 12,
        maxZoom: 16,
        cameraConstraint: CameraConstraint.containCenter(
          bounds: _cachedBounds,
        ),
        onTap: widget.onTap,
        onPositionChanged: widget.onPositionChanged,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
      ),
      children: [
        // Base overview layer (zoom 13) aktif di zoom 11-13 dan sebagai fallback luar koridor z16
        TileLayer(
          urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          tileProvider: widget.offlineBasePath != null
              ? OfflineFirstTileProvider(
                  mountainId: widget.mountainId,
                  offlineBasePath: widget.offlineBasePath!,
                  enableNetworkFallback: false,
                )
              : null,
          userAgentPackageName: 'ayo.mendaki.bersama',
          minZoom: 12,
          maxZoom: 14,
          minNativeZoom: 13,
          maxNativeZoom: 13,
        ),
        // Detail layer (zoom 16) aktif di zoom 14-16
        TileLayer(
          urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          tileProvider: widget.offlineBasePath != null
              ? OfflineFirstTileProvider(
                  mountainId: widget.mountainId,
                  offlineBasePath: widget.offlineBasePath!,
                  enableNetworkFallback: false,
                )
              : null,
          userAgentPackageName: 'ayo.mendaki.bersama',
          minZoom: 14,
          maxZoom: 16,
          minNativeZoom: 16,
          maxNativeZoom: 16,
        ),
        if (widget.polylines.isNotEmpty) PolylineLayer(polylines: widget.polylines),
        if (widget.markers.isNotEmpty) MarkerLayer(rotate: true, markers: widget.markers),
      ],
    );
  }
}
