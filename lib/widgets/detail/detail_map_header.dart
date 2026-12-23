import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mendaki/core/services/gpx_parser_service.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/models/waypoint.dart';
import 'package:mendaki/widgets/detail/terrain_3d_map.dart';
import 'package:mendaki/widgets/map/map_attribution_badge.dart';
import 'package:mendaki/widgets/map/map_marker.dart';

class DetailMapHeader extends StatefulWidget {
  final Mountain mountain;
  final VoidCallback? onBack;
  final VoidCallback? onDownloadTap;
  final bool isOfflineReady;
  final bool isDownloading;
  final double? downloadProgress;
  final ValueChanged<List<LatLng>>? onTrackPointsLoaded;

  const DetailMapHeader({
    super.key,
    required this.mountain,
    this.onBack,
    this.onDownloadTap,
    this.isOfflineReady = false,
    this.isDownloading = false,
    this.downloadProgress,
    this.onTrackPointsLoaded,
  });

  @override
  State<DetailMapHeader> createState() => _DetailMapHeaderState();
}

class _DetailMapHeaderState extends State<DetailMapHeader> {
  final MapController _mapController = MapController();
  List<Polyline> _polylines = [];
  List<Marker> _markers = [];
  late LatLng _mapCenter;
  bool _isMapExpanded = false;
  bool _is3dMode = false;
  GpxData? _gpxData;
  Waypoint? _selectedWaypoint;

  @override
  void initState() {
    super.initState();
    _initCoordinates();
    _loadGpxData();
  }

  @override
  void didUpdateWidget(covariant DetailMapHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mountain.id != widget.mountain.id) {
      _initCoordinates();
      _loadGpxData();
    }
  }

  void _initCoordinates() {
    _mapCenter = LatLng(
      widget.mountain.latitude ?? -2.5489,
      widget.mountain.longitude ?? 118.0149,
    );
  }

  Future<void> _loadGpxData() async {
    try {
      GpxData? gpxData;

      // 1. Tampilkan file GPX lokal dari penyimpanan terlebih dahulu (instan offline cache)
      final localFile = await GpxStorageService.getLocalGpxFile(
        widget.mountain.id,
      );
      if (localFile != null && await localFile.exists()) {
        gpxData = await GpxParserService.parseFile(localFile);
      }

      // Jika data lokal tersedia, langsung render agar pengguna tidak menunggu
      if (gpxData != null && mounted) {
        _buildMapElements(gpxData);
      }

      // 2. Jalankan sinkronisasi background via HTTP HEAD ETag (Stale-While-Revalidate)
      _syncGpxInBackground(hasExistingData: gpxData != null);
    } catch (e) {
      debugPrint('Error loading GPX for hero header map: $e');
    }
  }

  Future<void> _syncGpxInBackground({required bool hasExistingData}) async {
    try {
      final updatedFile = await GpxStorageService.checkAndSyncGpx(
        mountainId: widget.mountain.id,
      );

      // Jika ada versi baru yang diunduh dari Supabase
      if (updatedFile != null && mounted) {
        await GpxStorageService.saveDownloadedMountain(widget.mountain);
        final newGpxData = await GpxParserService.parseFile(updatedFile);
        if (!mounted) return;
        _buildMapElements(newGpxData);
      }
    } catch (e) {
      debugPrint('Error syncing GPX in background: $e');
    }
  }

  void _buildMapElements(GpxData gpxData) {
    _gpxData = gpxData;

    final polylines = <Polyline>[];
    final allPoints = <LatLng>[];

    // Warna seragam untuk seluruh polyline jalur
    const polylineColor = Color(0xFF0F5238);

    for (final track in gpxData.tracks) {
      final points = track.trackPoints
          .map((pt) => LatLng(pt.latitude, pt.longitude))
          .toList();

      if (points.isNotEmpty) {
        allPoints.addAll(points);

        // Polyline jalur rute (tanpa border)
        polylines.add(
          Polyline(points: points, strokeWidth: 3.5, color: polylineColor),
        );
      }
    }

    // Set Map Center ke rata-rata koordinat basecamp, jalur, atau koordinat gunung
    LatLng calculatedCenter = _mapCenter;
    final basecamps = gpxData.waypoints.where((w) => w.isBasecamp).toList();
    if (basecamps.isNotEmpty) {
      double totalLat = 0;
      double totalLng = 0;
      for (final b in basecamps) {
        totalLat += b.latitude;
        totalLng += b.longitude;
      }
      calculatedCenter = LatLng(
        totalLat / basecamps.length,
        totalLng / basecamps.length,
      );
    } else if (allPoints.isNotEmpty) {
      double totalLat = 0;
      double totalLng = 0;
      for (final p in allPoints) {
        totalLat += p.latitude;
        totalLng += p.longitude;
      }
      calculatedCenter = LatLng(
        totalLat / allPoints.length,
        totalLng / allPoints.length,
      );
    } else if (gpxData.waypoints.isNotEmpty) {
      calculatedCenter = LatLng(
        gpxData.waypoints.first.latitude,
        gpxData.waypoints.first.longitude,
      );
    }

    if (mounted) {
      setState(() {
        _polylines = polylines;
        _mapCenter = calculatedCenter;
        _rebuildMarkers();
      });
      widget.onTrackPointsLoaded?.call(allPoints);
      _fitBasecamps();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fitBasecamps();
      });
    } else {
      _polylines = polylines;
      _mapCenter = calculatedCenter;
      _rebuildMarkers();
    }
  }

  void _fitBasecamps() {
    if (!mounted) return;

    final keyPoints =
        _gpxData?.waypoints
            .where((w) => w.isBasecamp || w.isSummit)
            .map((w) => LatLng(w.latitude, w.longitude))
            .toList() ??
        [];

    final List<LatLng> targetPoints;
    if (keyPoints.isNotEmpty) {
      targetPoints = List<LatLng>.from(keyPoints);
      if (targetPoints.length == 1) {
        targetPoints.add(_mapCenter);
      }
    } else {
      final trackPoints = <LatLng>[];
      if (_gpxData != null) {
        for (final track in _gpxData!.tracks) {
          trackPoints.addAll(
            track.trackPoints.map((pt) => LatLng(pt.latitude, pt.longitude)),
          );
        }
      }
      if (trackPoints.isNotEmpty) {
        targetPoints = trackPoints;
      } else {
        targetPoints = [_mapCenter];
      }
    }

    var bounds = LatLngBounds.fromPoints(targetPoints);
    if (bounds.north == bounds.south && bounds.east == bounds.west) {
      bounds = LatLngBounds(
        LatLng(bounds.south - 0.02, bounds.west - 0.02),
        LatLng(bounds.north + 0.02, bounds.east + 0.02),
      );
    }

    final topPadding = MediaQuery.maybeOf(context)?.padding.top ?? 24.0;
    final padding = EdgeInsets.only(
      top: topPadding + (_isMapExpanded ? 64.0 : 72.0),
      bottom: _isMapExpanded ? 84.0 : 96.0,
      left: 48.0,
      right: 48.0,
    );

    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: padding,
          minZoom: 9.0,
          maxZoom: 14.0,
        ),
      );
    } catch (_) {
      try {
        _mapController.move(bounds.center, 11.0);
      } catch (_) {}
    }
  }

  void _onWaypointTap(Waypoint wpt) {
    setState(() {
      if (_selectedWaypoint == wpt) {
        _selectedWaypoint = null;
      } else {
        _selectedWaypoint = wpt;
      }
      _rebuildMarkers();
    });
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (_selectedWaypoint != null) {
      setState(() {
        _selectedWaypoint = null;
        _rebuildMarkers();
      });
    }
  }

  bool _isSummit(Waypoint wpt) => wpt.isSummit;
  bool _isBasecamp(Waypoint wpt) => wpt.isBasecamp;
  bool _isCamp(Waypoint wpt) => wpt.isCamp;
  bool _isDanger(Waypoint wpt) => wpt.isDanger;
  bool _isHelipad(Waypoint wpt) => wpt.isHelipad;

  void _rebuildMarkers() {
    if (_gpxData == null) return;

    final regularMarkers = <Marker>[];
    final campMarkers = <Marker>[];
    final helipadMarkers = <Marker>[];
    final dangerMarkers = <Marker>[];
    final summitMarkers = <Marker>[];
    final basecampMarkers = <Marker>[];
    Marker? selectedMarker;

    final labelMarkers = <Marker>[];
    Marker? selectedLabelMarker;

    for (final wpt in _gpxData!.waypoints) {
      final isSelected = _selectedWaypoint == wpt;
      final isSummit = _isSummit(wpt);
      final isBasecamp = !isSummit && _isBasecamp(wpt);
      final isDanger = !isSummit && !isBasecamp && _isDanger(wpt);
      final isHelipad =
          !isSummit && !isBasecamp && !isDanger && _isHelipad(wpt);
      final isCamp =
          !isSummit && !isBasecamp && !isDanger && !isHelipad && _isCamp(wpt);

      final marker = buildWaypointMapMarker(
        waypoint: wpt,
        isSelected: isSelected,
        isSummit: isSummit,
        isBasecamp: isBasecamp,
        isCamp: isCamp,
        isDanger: isDanger,
        isHelipad: isHelipad,
        showCampLabel: false,
        showSummitLabel: false,
        showDangerLabel: false,
        showHelipadLabel: false,
        rotate: false,
        hideLabel: true,
        onTap: () => _onWaypointTap(wpt),
      );

      final labelMarker = buildWaypointLabelMarker(
        waypoint: wpt,
        isSelected: isSelected,
        isSummit: isSummit,
        isBasecamp: isBasecamp,
        isCamp: isCamp,
        isDanger: isDanger,
        isHelipad: isHelipad,
        showCampLabel: false,
        showSummitLabel: false,
        showDangerLabel: false,
        showHelipadLabel: false,
        rotate: false,
        onTap: () => _onWaypointTap(wpt),
      );

      if (isSelected) {
        selectedMarker = marker;
        selectedLabelMarker = labelMarker;
      } else {
        if (isBasecamp) {
          basecampMarkers.add(marker);
        } else if (isSummit) {
          summitMarkers.add(marker);
        } else if (isDanger) {
          dangerMarkers.add(marker);
        } else if (isHelipad) {
          helipadMarkers.add(marker);
        } else if (isCamp) {
          campMarkers.add(marker);
        } else {
          regularMarkers.add(marker);
        }

        if (labelMarker != null) {
          labelMarkers.add(labelMarker);
        }
      }
    }

    // Urutan z-index dari belakang ke depan:
    // 1. Danger pins
    // 2. Regular pins
    // 3. Camp pins
    // 4. Helipad pins
    // 5. Summit pins
    // 6. Basecamp pins
    // 7. Pin yang sedang aktif
    // 8. Seluruh label waypoint (selalu di atas semua pin)
    // 9. Label marker yang sedang aktif (paling depan)
    final markers = <Marker>[
      ...dangerMarkers,
      ...regularMarkers,
      ...campMarkers,
      ...helipadMarkers,
      ...summitMarkers,
      ...basecampMarkers,
      ?selectedMarker,
      ...labelMarkers,
      ?selectedLabelMarker,
    ];

    _markers = markers;
  }

  void _setMapExpanded(bool expanded) {
    if (_isMapExpanded == expanded) return;
    setState(() {
      _isMapExpanded = expanded;
    });
    _fitBasecamps();
    // Setelah animasi ekspansi (350ms) selesai, trigger fit kembali agar center & zoom viewport akurat dengan ukuran baru
    Future.delayed(const Duration(milliseconds: 360), () {
      if (mounted) {
        _fitBasecamps();
      }
    });
  }

  LatLngBounds _calculateBounds() {
    // 22 km buffer ≈ 0.20 derajat
    const buffer = 0.20;
    double minLat = _mapCenter.latitude;
    double maxLat = _mapCenter.latitude;
    double minLng = _mapCenter.longitude;
    double maxLng = _mapCenter.longitude;

    if (_gpxData != null) {
      for (final track in _gpxData!.tracks) {
        for (final pt in track.trackPoints) {
          if (pt.latitude < minLat) minLat = pt.latitude;
          if (pt.latitude > maxLat) maxLat = pt.latitude;
          if (pt.longitude < minLng) minLng = pt.longitude;
          if (pt.longitude > maxLng) maxLng = pt.longitude;
        }
      }
      for (final wpt in _gpxData!.waypoints) {
        if (wpt.latitude < minLat) minLat = wpt.latitude;
        if (wpt.latitude > maxLat) maxLat = wpt.latitude;
        if (wpt.longitude < minLng) minLng = wpt.longitude;
        if (wpt.longitude > maxLng) maxLng = wpt.longitude;
      }
    }

    return LatLngBounds(
      LatLng(minLat - buffer, minLng - buffer),
      LatLng(maxLat + buffer, maxLng + buffer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final screenHeight = MediaQuery.of(context).size.height;
    final collapsedHeight = 380.0 + topPadding;
    final expandedHeight = (screenHeight * 0.78).clamp(540.0, 750.0);
    final totalHeight = _isMapExpanded ? expandedHeight : collapsedHeight;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
      height: totalHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Interactive Topo / OSM Map with GPX Polyline (Fullscreen under status bar)
          if (_is3dMode)
            Terrain3dMap(
              center: LatLng(
                widget.mountain.latitude ?? -2.5489,
                widget.mountain.longitude ?? 118.0149,
              ),
              gpxData: _gpxData,
            )
          else
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _mapCenter,
                initialZoom: 11.0,
                minZoom: 11,
                maxZoom: 16,
                onTap: _onMapTap,
                cameraConstraint: CameraConstraint.containCenter(
                  bounds: _calculateBounds(),
                ),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  userAgentPackageName: 'ayo.mendaki.bersama',
                  maxNativeZoom: 16,
                ),
                if (_polylines.isNotEmpty) PolylineLayer(polylines: _polylines),
                if (_markers.isNotEmpty) MarkerLayer(markers: _markers),
              ],
            ),

          // Bottom Vignette Gradient for Title & Elevation legibility
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 80,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.5),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Floating Top Navigation Bar (Back Button + Recenter)
          Positioned(
            top: topPadding + 6,
            left: 12,
            right: 12,
            child: Row(
              children: [
                // Circular Frosted Liquid Glass Back Button
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap:
                              widget.onBack ??
                              () => Navigator.of(context).maybePop(),
                          splashColor: AppTheme.primary.withValues(alpha: 0.12),
                          highlightColor: Colors.transparent,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.85),
                                  Colors.white.withValues(alpha: 0.58),
                                  Colors.white.withValues(alpha: 0.72),
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: 1.2,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.arrow_back_rounded,
                                color: AppTheme.onSurface,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),

                // 3D Terrain Toggle Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => setState(() => _is3dMode = !_is3dMode),
                          splashColor: AppTheme.primary.withValues(alpha: 0.12),
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: _is3dMode
                                    ? [
                                        AppTheme.primary.withValues(
                                          alpha: 0.92,
                                        ),
                                        AppTheme.primary.withValues(
                                          alpha: 0.80,
                                        ),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.85),
                                        Colors.white.withValues(alpha: 0.58),
                                        Colors.white.withValues(alpha: 0.72),
                                      ],
                                stops: _is3dMode
                                    ? const [0.0, 1.0]
                                    : const [0.0, 0.5, 1.0],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.terrain_rounded,
                                  color: _is3dMode
                                      ? Colors.white
                                      : AppTheme.primary,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '3D',
                                  style: TextStyle(
                                    color: _is3dMode
                                        ? Colors.white
                                        : AppTheme.onSurface,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 6),

                // Recenter Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            _fitBasecamps();
                          },
                          splashColor: AppTheme.primary.withValues(alpha: 0.12),
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.85),
                                  Colors.white.withValues(alpha: 0.58),
                                  Colors.white.withValues(alpha: 0.72),
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: 1.2,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.my_location_rounded,
                                  color: AppTheme.primary,
                                  size: 14,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Pusatkan',
                                  style: TextStyle(
                                    color: AppTheme.onSurface,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Expand / Collapse Map Toggle Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _setMapExpanded(!_isMapExpanded),
                          splashColor: AppTheme.primary.withValues(alpha: 0.12),
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.85),
                                  Colors.white.withValues(alpha: 0.58),
                                  Colors.white.withValues(alpha: 0.72),
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isMapExpanded
                                      ? Icons.close_fullscreen_rounded
                                      : Icons.open_in_full_rounded,
                                  color: AppTheme.primary,
                                  size: 14,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _isMapExpanded ? 'Perkecil' : 'Perbesar',
                                  style: const TextStyle(
                                    color: AppTheme.onSurface,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Map Attribution Badge (Kanan Atas, persis di bawah tombol aksi Pusatkan & Perbesar)
          Positioned(
            top: topPadding + 48,
            right: 12,
            child: const MapAttributionBadge(),
          ),

          // Bottom Content Overlay (Swipe Up to Expand, Swipe Down to Collapse)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (details) {
                final velocity = details.primaryVelocity;
                if (velocity != null) {
                  if (velocity < -80) {
                    // Swipe UP -> Peta Membesar!
                    _setMapExpanded(true);
                  } else if (velocity > 80) {
                    // Swipe DOWN -> Peta Kembali Normal
                    _setMapExpanded(false);
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Mountain Name & Elevation Badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            widget.mountain.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              height: 1.1,
                              shadows: [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.88),
                                      Colors.white.withValues(alpha: 0.60),
                                      Colors.white.withValues(alpha: 0.75),
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      '${widget.mountain.elevation}',
                                      style: const TextStyle(
                                        color: AppTheme.primary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    const Text(
                                      'MDPL',
                                      style: TextStyle(
                                        color: AppTheme.primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Indikator Drag/Swipe Handle Bar
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
