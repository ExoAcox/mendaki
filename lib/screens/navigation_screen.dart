import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:mendaki/core/services/gpx_parser_service.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/services/navigation_reminder_service.dart';
import 'package:mendaki/core/services/navigation_session_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/models/route.dart';
import 'package:mendaki/models/waypoint.dart';
import 'package:mendaki/widgets/navigation/navigation_finish_dialog.dart';
import 'package:mendaki/widgets/navigation/navigation_geo_utils.dart';
import 'package:mendaki/widgets/navigation/navigation_gps_notice.dart';
import 'package:mendaki/widgets/navigation/navigation_layer_builder.dart';
import 'package:mendaki/widgets/navigation/navigation_map_viewport.dart';
import 'package:mendaki/widgets/navigation/navigation_overlay_controls.dart';
import 'package:path_provider/path_provider.dart';

class NavigationScreen extends StatefulWidget {
  final Mountain mountain;
  final HikingRoute? selectedRoute;
  final double? mockDistanceKm;
  final LatLng? mockUserLocation;
  final double? mockAltitude;
  final List<LatLng>? mockTraveledPath;
  final DateTime? initialStartTime;
  final List<LatLng>? initialTraveledPath;
  @visibleForTesting
  final Stream<Position>? mockPositionStream;
  @visibleForTesting
  final Future<Position> Function()? mockFetchCurrentPosition;
  @visibleForTesting
  final Future<NavigationGpsIssue?> Function({required bool requestPermission})?
  mockCheckGpsAccess;
  @visibleForTesting
  final Future<bool> Function(NavigationGpsIssue issue)? mockOpenGpsSettings;
  @visibleForTesting
  final void Function(String mountainName)? onFarFromMountainReminder;
  @visibleForTesting
  final List<LatLng>? mockGpxPoints;

  const NavigationScreen({
    super.key,
    required this.mountain,
    this.selectedRoute,
    this.mockDistanceKm,
    this.mockUserLocation,
    this.mockAltitude,
    this.mockTraveledPath,
    this.initialStartTime,
    this.initialTraveledPath,
    this.mockPositionStream,
    this.mockFetchCurrentPosition,
    this.mockCheckGpsAccess,
    this.mockOpenGpsSettings,
    this.onFarFromMountainReminder,
    this.mockGpxPoints,
  });

  static const double maxBreadcrumbAccuracyMeters = 35.0;
  static const double farFromTrailKm = 5.0;
  static const double autoStopTrailDistanceKm = 10.0;

  @visibleForTesting
  static LocationSettings buildLocationSettings({
    required String mountainName,
    TargetPlatform? platformOverride,
  }) {
    final platform = platformOverride ?? defaultTargetPlatform;
    if (!kIsWeb && platform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'Sesi navigasi aktif',
          notificationText: 'Kamu sedang mendaki $mountainName',
          notificationChannelName: 'Navigasi Pendakian',
          notificationIcon: const AndroidResource(
            name: 'ic_notification',
            defType: 'drawable',
          ),
          color: const Color(0xFF006D48),
          enableWakeLock: false,
          enableWifiLock: false,
          setOngoing: true,
        ),
      );
    }
    if (!kIsWeb &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS)) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.fitness,
        distanceFilter: 15,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 15,
    );
  }

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MapController _mapController = MapController();

  // Lokasi & Jarak ke Gunung
  double? _distanceToMountainKm;
  bool _isFarFromMountain = false;
  bool _hasUserPosition = false;
  LatLng? _mountainCenter;
  StreamSubscription<Position>? _positionStreamSub;
  StreamSubscription<ServiceStatus>? _serviceStatusSub;
  StreamSubscription<MapEvent>? _mapEventSub;
  NavigationGpsIssue? _gpsIssue;
  String? _offlineBasePath;

  // GPX Data, Polylines & Markers
  GpxData? _gpxData;
  List<LatLng> _gpxReferencePoints = [];
  List<Polyline> _baseGpxPolylines = [];
  List<Polyline> _polylines = [];
  final List<LatLng> _breadcrumbPath = [];
  List<Marker> _markers = [];
  Waypoint? _selectedWaypoint;
  bool _showAllLabels = false;

  // Pulse animation untuk radar GPS pin pengguna
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Lokasi Pendaki & Kamera
  late LatLng _currentPosition;
  late LatLng _mapCenter;
  double _currentRotation = 0.0;
  double? _userHeading;
  double? _currentAltitude;

  // Tracking Durasi Navigasi & Penyimpanan Sesi
  late final DateTime _startTime;
  late final ValueNotifier<Duration> _elapsedDurationNotifier;
  Timer? _durationTimer;
  double _distanceTraveledKm = 0.0;
  static const Duration _sessionSaveInterval = Duration(seconds: 30);
  DateTime? _lastSessionSaveTime;
  bool _hasUnsavedSessionChanges = false;
  bool _isSessionFinished = false;
  bool _isAppInBackground = false;
  bool _hasPendingUiSync = false;
  bool _isRefreshingPosition = false;
  bool _isHandlingGpsAction = false;
  bool _wasNearMountain = false;
  bool _hasSentFarReminder = false;
  bool _isGpsAutoStoppedFar = false;
  bool _isGpxLoadComplete = false;

  bool get _canRefreshPositionOnDemand =>
      widget.mockFetchCurrentPosition != null ||
      widget.mockCheckGpsAccess != null ||
      (widget.mockDistanceKm == null && widget.mockPositionStream == null);

  bool get _usesRealLocationStream =>
      widget.mockFetchCurrentPosition == null &&
      widget.mockPositionStream == null &&
      widget.mockCheckGpsAccess == null &&
      widget.mockDistanceKm == null;

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _elapsedDurationNotifier.value = DateTime.now().difference(_startTime);
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isAppInBackground) return;
      _elapsedDurationNotifier.value = DateTime.now().difference(_startTime);
      if (_hasUnsavedSessionChanges) {
        _saveSession();
      }
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentAltitude = widget.mockAltitude;
    if (widget.initialTraveledPath != null) {
      _breadcrumbPath.addAll(widget.initialTraveledPath!);
    }
    if (widget.mockTraveledPath != null) {
      _breadcrumbPath.addAll(widget.mockTraveledPath!);
    }
    if (widget.mockGpxPoints != null) {
      _gpxReferencePoints = List<LatLng>.from(widget.mockGpxPoints!);
    }
    _isGpxLoadComplete =
        widget.mockGpxPoints != null || widget.mockPositionStream != null;
    _wasNearMountain = _breadcrumbPath.isNotEmpty;
    _distanceTraveledKm = NavigationGeoUtils.calculatePathDistanceKm(
      _breadcrumbPath,
    );
    _rebuildPolylines();
    _startTime = widget.initialStartTime ?? DateTime.now();
    _elapsedDurationNotifier = ValueNotifier<Duration>(
      DateTime.now().difference(_startTime),
    );
    _saveSession(force: true);

    _startDurationTimer();

    _mountainCenter = LatLng(
      widget.mountain.latitude ?? -7.4542,
      widget.mountain.longitude ?? 110.4397,
    );
    _mapCenter = _mountainCenter!;
    _currentPosition = widget.mockUserLocation ?? _mountainCenter!;

    _initPulseAnimation();
    _initBasePath();

    _mapEventSub = _mapController.mapEventStream.listen((event) {
      if (mounted && event.camera.rotation != _currentRotation) {
        setState(() {
          _currentRotation = event.camera.rotation;
        });
      }
    });

    // Muat data GPX peta langsung tanpa gatekeeper
    _loadGpxData();

    // Inisialisasi pengecekan lokasi secara non-blocking di background
    if (widget.mockPositionStream != null) {
      if (widget.mockDistanceKm != null) {
        final distKm = widget.mockDistanceKm!;
        _distanceToMountainKm = distKm;
        _isFarFromMountain = distKm > NavigationScreen.farFromTrailKm;
        _hasUserPosition = true;
      }
      _positionStreamSub = widget.mockPositionStream!.listen(
        _updateUserPosition,
        onError: _handleLocationStreamError,
        onDone: () => _positionStreamSub = null,
      );
    } else if (widget.mockDistanceKm != null &&
        widget.mockCheckGpsAccess == null) {
      final distKm = widget.mockDistanceKm!;
      _distanceToMountainKm = distKm;
      _isFarFromMountain = distKm > NavigationScreen.farFromTrailKm;
      _hasUserPosition = true;
    } else {
      if (widget.mockDistanceKm != null) {
        final distKm = widget.mockDistanceKm!;
        _distanceToMountainKm = distKm;
        _isFarFromMountain = distKm > NavigationScreen.farFromTrailKm;
      }
      _initLocationInBackground();
      if (_usesRealLocationStream) {
        _startServiceStatusListener();
      }
    }
  }

  Future<void> _initBasePath() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      if (mounted) {
        setState(() {
          _offlineBasePath = appDir.path;
        });
      }
    } catch (_) {}
  }

  void _initPulseAnimation() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.8,
    ).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
  }

  void _setGpsIssue(NavigationGpsIssue? issue) {
    if (_gpsIssue == issue) return;
    _gpsIssue = issue;
    if (_isAppInBackground) {
      _hasPendingUiSync = true;
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<NavigationGpsIssue?> _checkGpsAccess({
    required bool requestPermission,
  }) async {
    if (widget.mockCheckGpsAccess != null) {
      return widget.mockCheckGpsAccess!(requestPermission: requestPermission);
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return NavigationGpsIssue.serviceDisabled;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestPermission) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return NavigationGpsIssue.permissionDeniedForever;
    }
    if (permission == LocationPermission.denied) {
      return NavigationGpsIssue.permissionDenied;
    }
    return null;
  }

  void _startServiceStatusListener() {
    _serviceStatusSub?.cancel();
    try {
      _serviceStatusSub = Geolocator.getServiceStatusStream().listen((status) {
        if (!mounted || _isSessionFinished) return;
        if (status == ServiceStatus.disabled) {
          _positionStreamSub?.cancel();
          _positionStreamSub = null;
          _setGpsIssue(NavigationGpsIssue.serviceDisabled);
        } else if (status == ServiceStatus.enabled &&
            _gpsIssue == NavigationGpsIssue.serviceDisabled &&
            !_isAppInBackground) {
          _refreshCurrentPositionOnDemand();
        }
      }, onError: (err) => debugPrint('Error GPS status stream: $err'));
    } catch (e) {
      debugPrint('Error listening GPS status stream: $e');
    }
  }

  Future<void> _openGpsSettings(NavigationGpsIssue issue) async {
    if (widget.mockOpenGpsSettings != null) {
      await widget.mockOpenGpsSettings!(issue);
      return;
    }
    if (issue == NavigationGpsIssue.serviceDisabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  /// Pengecekan GPS di background tanpa memblokir tampilan peta
  Future<void> _initLocationInBackground() async {
    try {
      final issue = await _checkGpsAccess(requestPermission: true);
      if (issue != null) {
        _setGpsIssue(issue);
        return;
      }
      _setGpsIssue(null);

      if (mounted &&
          !_isSessionFinished &&
          _positionStreamSub == null &&
          _usesRealLocationStream) {
        _startLocationStream();
      }

      if (widget.mockFetchCurrentPosition == null && !_hasUserPosition) {
        try {
          final lastPos = await Geolocator.getLastKnownPosition();
          if (lastPos != null &&
              mounted &&
              !_isSessionFinished &&
              !_hasUserPosition) {
            _updateUserPosition(lastPos, recordBreadcrumb: false);
          }
        } catch (e) {
          debugPrint('Info GPS last known: $e');
        }
      }

      try {
        final pos = widget.mockFetchCurrentPosition != null
            ? await widget.mockFetchCurrentPosition!()
            : await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.high,
                  timeLimit: Duration(seconds: 15),
                ),
              );
        _updateUserPosition(pos);
      } catch (e) {
        debugPrint('Info GPS initial fix: $e');
      }
    } catch (e) {
      debugPrint('Info GPS background: $e');
    }
  }

  void _rebuildPolylines() {
    _polylines = [
      ..._baseGpxPolylines,
      ...NavigationLayerBuilder.buildBreadcrumbPolylines(_breadcrumbPath),
    ];
  }

  double _calculateDistanceToTrailOrMountainKm(LatLng userLoc) {
    final nearestTrailKm = NavigationGeoUtils.calculateNearestPointDistanceKm(
      userLoc,
      _gpxReferencePoints,
    );
    if (nearestTrailKm != null) return nearestTrailKm;

    final center = _mountainCenter ?? const LatLng(-7.4542, 110.4397);
    return Geolocator.distanceBetween(
          userLoc.latitude,
          userLoc.longitude,
          center.latitude,
          center.longitude,
        ) /
        1000.0;
  }

  void _updateUserPosition(Position pos, {bool recordBreadcrumb = true}) {
    if (!mounted || _isSessionFinished) return;

    final userLoc = LatLng(pos.latitude, pos.longitude);
    final distKm = _calculateDistanceToTrailOrMountainKm(userLoc);
    final isFar = distKm > NavigationScreen.farFromTrailKm;

    if (!isFar) {
      _wasNearMountain = true;
      if (_isGpsAutoStoppedFar) {
        _isGpsAutoStoppedFar = false;
        if (_usesRealLocationStream) {
          _startLocationStream();
        }
      }
    }

    // Rekam titik koordinat jejak langkah (breadcrumb trace path)
    if (recordBreadcrumb &&
        !isFar &&
        pos.accuracy <= NavigationScreen.maxBreadcrumbAccuracyMeters) {
      if (_breadcrumbPath.isEmpty) {
        _breadcrumbPath.add(userLoc);
        _saveSession();
      } else {
        final last = _breadcrumbPath.last;
        final dist = Geolocator.distanceBetween(
          last.latitude,
          last.longitude,
          userLoc.latitude,
          userLoc.longitude,
        );
        if (dist >= 3.0) {
          _breadcrumbPath.add(userLoc);
          _distanceTraveledKm += dist / 1000.0;
          _saveSession();
        }
      }
    }

    if (isFar && _wasNearMountain && _isGpxLoadComplete) {
      if (_hasUnsavedSessionChanges) {
        _saveSession(force: true);
      }
      if (!_hasSentFarReminder) {
        _hasSentFarReminder = true;
        if (widget.onFarFromMountainReminder != null) {
          widget.onFarFromMountainReminder!(widget.mountain.name);
        } else {
          NavigationReminderService.showFarFromMountainReminder(
            mountainName: widget.mountain.name,
          );
        }
      }
      if (distKm > NavigationScreen.autoStopTrailDistanceKm &&
          !_isGpsAutoStoppedFar) {
        _isGpsAutoStoppedFar = true;
        _positionStreamSub?.cancel();
        _positionStreamSub = null;
      }
    }

    _currentPosition = userLoc;
    _distanceToMountainKm = distKm;
    _isFarFromMountain = isFar;
    _hasUserPosition = true;
    _currentAltitude = pos.altitude;
    if (pos.heading >= 0) {
      _userHeading = pos.heading;
    }

    if (_isAppInBackground) {
      _hasPendingUiSync = true;
      return;
    }

    setState(() {
      _rebuildPolylines();
      _rebuildMarkers();
    });

    // Jika dekat gunung, arahkan kamera ke GPS user.
    // Jika jauh dari gunung, jangan fokus ke marker GPS, tetap fokus di gunung.
    if (!isFar) {
      _focusGps();
    }
  }

  void _handleLocationStreamError(Object err) {
    debugPrint('Error GPS stream: $err');
    _positionStreamSub?.cancel();
    _positionStreamSub = null;
    if (!mounted || _isSessionFinished) return;
    if (err is LocationServiceDisabledException) {
      _setGpsIssue(NavigationGpsIssue.serviceDisabled);
    } else if (err is PermissionDeniedException) {
      _checkGpsAccess(requestPermission: false).then((issue) {
        if (mounted && !_isSessionFinished && issue != null) {
          _setGpsIssue(issue);
        }
      });
    }
  }

  void _startLocationStream() {
    if (!mounted || _isSessionFinished || _isAppInBackground) return;
    _positionStreamSub?.cancel();
    _positionStreamSub =
        Geolocator.getPositionStream(
          locationSettings: NavigationScreen.buildLocationSettings(
            mountainName: widget.mountain.name,
          ),
        ).listen(
          _updateUserPosition,
          onError: _handleLocationStreamError,
          onDone: () => _positionStreamSub = null,
        );
  }

  /// Memuat GPX dan menyusun polyline & marker peta
  Future<void> _loadGpxData() async {
    try {
      GpxData? parsed;

      final localFile = await GpxStorageService.getLocalGpxFile(
        widget.mountain.id,
      );
      if (localFile != null && await localFile.exists()) {
        parsed = await GpxParserService.parseFile(localFile);
      }

      if (parsed != null) {
        _buildMapElements(parsed);
      }
    } catch (e) {
      debugPrint('Error loading GPX in NavigationScreen: $e');
    } finally {
      _isGpxLoadComplete = true;
    }
  }

  void _buildMapElements(GpxData gpxData) {
    _gpxData = gpxData;
    final polylines = NavigationLayerBuilder.buildGpxPolylines(gpxData);

    final allPoints = <LatLng>[];
    for (final track in gpxData.tracks) {
      allPoints.addAll(
        track.trackPoints.map((pt) => LatLng(pt.latitude, pt.longitude)),
      );
    }

    _gpxReferencePoints = gpxData.waypoints
        .map((w) => LatLng(w.latitude, w.longitude))
        .toList();
    if (_hasUserPosition) {
      _distanceToMountainKm = _calculateDistanceToTrailOrMountainKm(
        _currentPosition,
      );
      _isFarFromMountain =
          _distanceToMountainKm! > NavigationScreen.farFromTrailKm;
      if (!_isFarFromMountain) {
        _wasNearMountain = true;
      }
    }

    LatLng calculatedCenter = _mapCenter;
    if (allPoints.isNotEmpty) {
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
        _baseGpxPolylines = polylines;
        _rebuildPolylines();
        _mapCenter = calculatedCenter;
        _rebuildMarkers();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isFarFromMountain || !_hasUserPosition) {
          _focusMountain();
        } else {
          _focusGps();
        }
      });
    } else {
      _baseGpxPolylines = polylines;
      _rebuildPolylines();
      _mapCenter = calculatedCenter;
      _rebuildMarkers();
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

  void _focusGps({double zoom = 16}) {
    try {
      _mapController.move(_currentPosition, zoom);
    } catch (_) {}
  }

  void _focusMountain({double zoom = 14.0}) {
    if (!mounted) return;
    setState(() {
      _currentRotation = 0.0;
    });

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
      top: topPadding + 88.0,
      bottom: 120.0,
      left: 48.0,
      right: 48.0,
    );

    try {
      _mapController.rotate(0.0);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: padding,
          minZoom: 11.0,
          maxZoom: 14.0,
        ),
      );
    } catch (_) {
      try {
        _mapController.move(bounds.center, zoom);
        _mapController.rotate(0.0);
      } catch (_) {}
    }
  }

  void _rebuildMarkers() {
    _markers = NavigationLayerBuilder.buildNavigationMarkers(
      gpxData: _gpxData,
      selectedWaypoint: _selectedWaypoint,
      hasUserPosition: _hasUserPosition,
      currentPosition: _currentPosition,
      pulseAnimation: _pulseAnimation,
      userHeading: _userHeading,
      showAllLabels: _showAllLabels,
      onWaypointTap: _onWaypointTap,
    );
  }

  void _toggleAllLabels() {
    setState(() {
      _showAllLabels = !_showAllLabels;
      _rebuildMarkers();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_isSessionFinished && _hasUnsavedSessionChanges) {
      _saveSession(force: true);
    }
    _durationTimer?.cancel();
    _positionStreamSub?.cancel();
    _serviceStatusSub?.cancel();
    _mapEventSub?.cancel();
    _pulseController.dispose();
    _elapsedDurationNotifier.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _isAppInBackground = true;
        _stopDurationTimer();
        if (_pulseController.isAnimating) {
          _pulseController.stop();
        }
        if (_hasUnsavedSessionChanges) {
          _saveSession(force: true);
        }
      case AppLifecycleState.inactive:
        if (_hasUnsavedSessionChanges) {
          _saveSession(force: true);
        }
      case AppLifecycleState.resumed:
        final wasInBackground = _isAppInBackground;
        _isAppInBackground = false;
        _startDurationTimer();
        if (!_pulseController.isAnimating) {
          _pulseController.repeat();
        }
        if (wasInBackground && _hasPendingUiSync && mounted) {
          _hasPendingUiSync = false;
          setState(() {
            _rebuildPolylines();
            _rebuildMarkers();
          });
          if (!_isFarFromMountain && _hasUserPosition) {
            _focusGps();
          }
        }
        if (wasInBackground && _gpsIssue != null) {
          _refreshCurrentPositionOnDemand();
        } else if (wasInBackground &&
            _gpsIssue == null &&
            _positionStreamSub == null &&
            _usesRealLocationStream) {
          _startLocationStream();
        }
        if (_hasUnsavedSessionChanges) {
          _saveSession();
        }
    }
  }

  void _saveSession({bool force = false}) {
    if (_isSessionFinished) return;
    final now = DateTime.now();
    final isDue =
        _lastSessionSaveTime == null ||
        now.difference(_lastSessionSaveTime!) >= _sessionSaveInterval;
    if (!force && !isDue) {
      _hasUnsavedSessionChanges = true;
      return;
    }

    _lastSessionSaveTime = now;
    _hasUnsavedSessionChanges = false;
    NavigationSessionService.saveActiveSession(
      ActiveNavigationSession(
        mountain: widget.mountain,
        selectedRoute: widget.selectedRoute,
        startTime: _startTime,
        traveledPath: List<LatLng>.from(_breadcrumbPath),
      ),
    );
  }

  void _finishNavigation() {
    _isSessionFinished = true;
    _hasUnsavedSessionChanges = false;
    _stopDurationTimer();
    _positionStreamSub?.cancel();
    _positionStreamSub = null;
    _serviceStatusSub?.cancel();
    _serviceStatusSub = null;
    NavigationReminderService.cancelReminder();
    NavigationSessionService.clearActiveSession();
    Navigator.of(context).pop();
  }

  void _showFinishConfirmationDialog() {
    NavigationFinishDialog.show(
      context,
      mountain: widget.mountain,
      route: widget.selectedRoute,
      distanceTraveledKm: _distanceTraveledKm,
      elapsed: DateTime.now().difference(_startTime),
      onFinish: _finishNavigation,
    );
  }

  Future<void> _handleGpsIssueAction({bool fromFindMe = false}) async {
    final currentIssue = _gpsIssue;
    if (currentIssue == null || _isHandlingGpsAction) return;
    _isHandlingGpsAction = true;

    try {
      if (currentIssue == NavigationGpsIssue.permissionDenied) {
        final nextIssue = await _checkGpsAccess(requestPermission: true);
        if (!mounted || _isSessionFinished) return;

        if (nextIssue == null) {
          _setGpsIssue(null);
          _refreshCurrentPositionOnDemand();
        } else if (nextIssue == NavigationGpsIssue.permissionDenied) {
          _setGpsIssue(nextIssue);
          AppSnackBar.showInfo(
            context,
            'Izin lokasi diperlukan untuk melacak posisi Anda',
            duration: const Duration(seconds: 3),
          );
        } else {
          _setGpsIssue(nextIssue);
          NavigationGpsPermissionDialog.show(
            context,
            issue: nextIssue,
            onOpenSettings: () => _openGpsSettings(nextIssue),
          );
        }
        return;
      }

      if (fromFindMe) {
        NavigationGpsPermissionDialog.show(
          context,
          issue: currentIssue,
          onOpenSettings: () => _openGpsSettings(currentIssue),
        );
      } else {
        await _openGpsSettings(currentIssue);
      }
    } catch (e) {
      debugPrint('Info GPS action: $e');
    } finally {
      _isHandlingGpsAction = false;
    }
  }

  void _handleFindMeTap() {
    if (_gpsIssue != null) {
      _handleGpsIssueAction(fromFindMe: true);
      return;
    }

    if (_isFarFromMountain) {
      final msg = _distanceToMountainKm != null
          ? 'Lokasi Anda terlalu jauh (${_distanceToMountainKm!.toStringAsFixed(1)} km dari gunung)'
          : 'Lokasi Anda terlalu jauh dari gunung';
      AppSnackBar.showInfo(context, msg, duration: const Duration(seconds: 2));
    } else if (_hasUserPosition) {
      _focusGps();
    }

    if (_canRefreshPositionOnDemand) {
      _refreshCurrentPositionOnDemand(
        requestPermissionIfDenied: true,
        fromUserTap: true,
      );
    }
  }

  Future<void> _refreshCurrentPositionOnDemand({
    bool requestPermissionIfDenied = false,
    bool fromUserTap = false,
  }) async {
    if (_isRefreshingPosition || _isSessionFinished || !mounted) return;
    _isRefreshingPosition = true;
    try {
      if (widget.mockFetchCurrentPosition != null &&
          widget.mockCheckGpsAccess == null) {
        try {
          final pos = await widget.mockFetchCurrentPosition!();
          if (mounted && !_isSessionFinished) {
            _updateUserPosition(pos);
          }
        } catch (e) {
          debugPrint('Info GPS Find Me: $e');
          if (fromUserTap &&
              !_hasUserPosition &&
              mounted &&
              !_isSessionFinished) {
            AppSnackBar.showInfo(
              context,
              'Sinyal GPS belum ditemukan. Pastikan berada di area terbuka.',
              duration: const Duration(seconds: 3),
            );
          }
        }
        return;
      }

      final issue = await _checkGpsAccess(
        requestPermission: requestPermissionIfDenied,
      );
      if (issue != null) {
        _setGpsIssue(issue);
        return;
      }
      _setGpsIssue(null);

      if (mounted &&
          !_isSessionFinished &&
          !_isAppInBackground &&
          _positionStreamSub == null &&
          _usesRealLocationStream) {
        _startLocationStream();
      }

      try {
        final pos = widget.mockFetchCurrentPosition != null
            ? await widget.mockFetchCurrentPosition!()
            : await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.high,
                  timeLimit: Duration(seconds: 15),
                ),
              );

        if (mounted && !_isSessionFinished) {
          _updateUserPosition(pos);
        }
      } catch (e) {
        debugPrint('Info GPS Find Me: $e');
        if (!_hasUserPosition && widget.mockFetchCurrentPosition == null) {
          try {
            final lastPos = await Geolocator.getLastKnownPosition();
            if (lastPos != null &&
                mounted &&
                !_isSessionFinished &&
                !_hasUserPosition) {
              _updateUserPosition(lastPos, recordBreadcrumb: false);
            }
          } catch (lastErr) {
            debugPrint('Info GPS last known: $lastErr');
          }
        }
        if (fromUserTap &&
            !_hasUserPosition &&
            mounted &&
            !_isSessionFinished) {
          AppSnackBar.showInfo(
            context,
            'Sinyal GPS belum ditemukan. Pastikan berada di area terbuka.',
            duration: const Duration(seconds: 3),
          );
        }
      }
    } catch (e) {
      debugPrint('Info GPS Find Me: $e');
    } finally {
      _isRefreshingPosition = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showFinishConfirmationDialog();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // 1. Clean Fullscreen Interactive Map Viewport
            Positioned.fill(
              child: NavigationMapViewport(
                mapController: _mapController,
                initialCenter: _mapCenter,
                initialZoom: 14.0,
                initialRotation: _isFarFromMountain
                    ? 0.0
                    : NavigationGeoUtils.calculateSummitUpRotation(
                        _currentPosition,
                        NavigationGeoUtils.findSummitCoordinate(
                          _gpxData,
                          _mountainCenter ?? _currentPosition,
                        ),
                      ),
                offlineBasePath: _offlineBasePath,
                mountainId: widget.mountain.id,
                polylines: _polylines,
                markers: _markers,
                onTap: _onMapTap,
                onPositionChanged: (camera, hasGesture) {
                  if (camera.rotation != _currentRotation) {
                    setState(() {
                      _currentRotation = camera.rotation;
                    });
                  }
                },
              ),
            ),

            // 2. Overlay Controls & Metrics (Atribusi, Far Notice, Metrics Chip, Finish Button, Floating Controls)
            NavigationOverlayControls(
              isFarFromMountain: _isFarFromMountain,
              distanceToMountainKm: _distanceToMountainKm,
              elapsedDurationListenable: _elapsedDurationNotifier,
              currentAltitude: _currentAltitude,
              distanceTraveledKm: _distanceTraveledKm,
              currentRotation: _currentRotation,
              showAllLabels: _showAllLabels,
              onFinishTap: _showFinishConfirmationDialog,
              onToggleLabelsTap: _toggleAllLabels,
              onCompassTap: () {
                setState(() {
                  _currentRotation = 0.0;
                });
                _mapController.rotate(0.0);
              },
              onFindMeTap: _handleFindMeTap,
              gpsIssue: _gpsIssue,
              onGpsIssueActionTap: () =>
                  _handleGpsIssueAction(fromFindMe: false),
            ),
          ],
        ),
      ),
    );
  }
}
