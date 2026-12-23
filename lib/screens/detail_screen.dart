import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mendaki/core/services/download_service.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/services/offline_map_service.dart';
import 'package:mendaki/core/services/supabase_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/screens/navigation_screen.dart';
import 'package:mendaki/widgets/detail/detail_bottom_bar.dart';
import 'package:mendaki/widgets/detail/detail_map_header.dart';
import 'package:mendaki/widgets/detail/detail_quick_stats.dart';
import 'package:mendaki/widgets/detail/detail_route_item.dart';
import 'package:mendaki/widgets/common/feedback_prompt.dart';

class DetailScreen extends StatefulWidget {
  final Mountain mountain;

  const DetailScreen({super.key, required this.mountain});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Mountain _mountain;
  bool _isLoadingDetail = false;
  bool _isOfflineReady = false;
  int? _estimatedMapSizeBytes;
  List<LatLng>? _loadedTrackPoints;

  bool get _isDownloading =>
      DownloadService.instance.isDownloadingMap(_mountain.id);
  double get _downloadProgress =>
      DownloadService.instance.getMapProgress(_mountain.id);

  @override
  void initState() {
    super.initState();
    _mountain = widget.mountain;
    DownloadService.instance.addListener(_onDownloadServiceUpdate);
    _updateEstimatedMapSize();
    _checkOfflineStatus();
    _loadMountainDetail();
  }

  @override
  void dispose() {
    DownloadService.instance.removeListener(_onDownloadServiceUpdate);
    super.dispose();
  }

  void _onDownloadServiceUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadMountainDetail() async {
    // Jika rute sudah ada (misal dari Library/Home cache), tampilkan langsung
    // dan tetap sinkronkan data terbaru dari API secara background.
    final hasCachedRoutes = _mountain.routes.isNotEmpty;
    if (!hasCachedRoutes) {
      setState(() {
        _isLoadingDetail = true;
      });
    }

    try {
      final detail = await SupabaseService.getMountainDetail(_mountain.id);
      if (!mounted) return;

      if (detail != null) {
        final updated = detail.copyWith(
          isGpxReady: _mountain.isGpxReady || detail.isGpxReady,
          isMapReady:
              _mountain.isMapReady || _isOfflineReady || detail.isMapReady,
        );

        setState(() {
          _mountain = updated;
          _isLoadingDetail = false;
        });
        _updateEstimatedMapSize();

        // Simpan pembaruan metadata ke cache lokal jika gunung sudah diunduh
        if (updated.isGpxReady || updated.isMapReady) {
          await GpxStorageService.saveDownloadedMountain(updated);
        }
      }
    } catch (e) {
      debugPrint('Error loading mountain detail: $e');
    } finally {
      if (mounted && _isLoadingDetail) {
        setState(() {
          _isLoadingDetail = false;
        });
      }
    }
  }

  Future<void> _checkOfflineStatus() async {
    final isReady = await OfflineMapService.isOfflineMapDownloaded(
      _mountain.id,
    );
    if (mounted) {
      setState(() {
        _isOfflineReady = isReady;
      });
    }
  }

  void _onTrackPointsLoaded(List<LatLng> points) {
    if (!mounted) return;
    _loadedTrackPoints = points;
    _updateEstimatedMapSize();
  }

  void _updateEstimatedMapSize() {
    List<LatLng>? trackPoints = _loadedTrackPoints;
    if (trackPoints == null || trackPoints.isEmpty) {
      final routePoints = _mountain.routes
          .expand((r) => r.trackPoints)
          .map((p) => LatLng(p.latitude, p.longitude))
          .toList();
      if (routePoints.isNotEmpty) {
        trackPoints = routePoints;
      }
    }

    final hasCoords =
        _mountain.latitude != null && _mountain.longitude != null;
    if (!hasCoords && (trackPoints == null || trackPoints.isEmpty)) {
      if (_estimatedMapSizeBytes != null) {
        setState(() {
          _estimatedMapSizeBytes = null;
        });
      }
      return;
    }

    final estimatedBytes = OfflineMapService.estimateOfflineMapSizeBytes(
      centerLat: _mountain.latitude ?? -7.455,
      centerLng: _mountain.longitude ?? 110.435,
      trackPoints: trackPoints,
      zoomLevels: OfflineMapService.defaultZoomLevels,
    );

    if (_estimatedMapSizeBytes != estimatedBytes) {
      setState(() {
        _estimatedMapSizeBytes = estimatedBytes;
      });
    }
  }

  Future<void> _downloadOfflinePackage() async {
    if (_isDownloading) return;

    try {
      final success = await DownloadService.instance.startMapDownload(
        _mountain,
      );
      if (!mounted) return;

      if (success) {
        setState(() {
          _isOfflineReady = true;
          _mountain = _mountain.copyWith(isMapReady: true);
        });

        AppSnackBar.showSuccess(
          context,
          'Map offline ${_mountain.name} berhasil disimpan!',
        );
      } else {
        final wasCancelled = DownloadService.instance.consumeWasCancelled(
          _mountain.id,
          DownloadType.map,
        );
        if (wasCancelled) {
          AppSnackBar.showInfo(
            context,
            'Unduhan map ${_mountain.name} dibatalkan',
          );
        } else {
          AppSnackBar.showError(
            context,
            'Gagal mengunduh map ${_mountain.name}',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Gagal mengunduh map: $e',
        );
      }
    }
  }

  void _startNavigation() {
    final activeRoute = _mountain.routes.isNotEmpty
        ? _mountain.routes.first
        : null;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            NavigationScreen(mountain: _mountain, selectedRoute: activeRoute),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final routes = _mountain.routes;

    return Scaffold(
      backgroundColor: colors.surface,
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Map Header (Immersive fullscreen top)
            DetailMapHeader(
              mountain: _mountain,
              onDownloadTap: _downloadOfflinePackage,
              isOfflineReady: _isOfflineReady,
              isDownloading: _isDownloading,
              downloadProgress: _downloadProgress,
              onTrackPointsLoaded: _onTrackPointsLoaded,
            ),

            // Quick Stats Floating Strip (overlapping hero with negative transform)
            Transform.translate(
              offset: const Offset(0, -18),
              child: DetailQuickStats(mountain: _mountain),
            ),

            // Daftar Jalur Pendakian
            if (_isLoadingDetail)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 32),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Memuat detail jalur pendakian...',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else if (routes.isNotEmpty) ...[
              DetailRouteItem(
                routes: routes,
                peakElevation: _mountain.elevation,
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: FeedbackPrompt(title: 'Jalur belum tersedia?'),
              ),
            ] else ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: FeedbackPrompt(title: 'Jalur belum tersedia?'),
              ),
            ],
            const SizedBox(height: 96),
          ],
        ),
      ),
      bottomNavigationBar: DetailBottomBar(
        onStartNavigation: _startNavigation,
        onDownloadGpx: _downloadOfflinePackage,
        isDownloading: _isDownloading,
        isOfflineReady: _isOfflineReady,
        downloadProgress: _downloadProgress,
        estimatedMapSizeBytes: _estimatedMapSizeBytes,
      ),
    );
  }
}
