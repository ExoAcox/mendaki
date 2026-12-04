import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mendaki/core/services/download_service.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/core/services/supabase_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/screens/detail_screen.dart';
import 'package:mendaki/widgets/common/telemetry_item.dart';

class MapMountainPreviewCard extends StatefulWidget {
  final Mountain mountain;
  final VoidCallback onClose;

  const MapMountainPreviewCard({
    super.key,
    required this.mountain,
    required this.onClose,
  });

  @override
  State<MapMountainPreviewCard> createState() => _MapMountainPreviewCardState();
}

class _MapMountainPreviewCardState extends State<MapMountainPreviewCard> {
  bool _isGpxDownloaded = false;

  bool get _isDownloading =>
      DownloadService.instance.isDownloadingGpx(widget.mountain.id);
  double get _downloadProgress =>
      DownloadService.instance.getGpxProgress(widget.mountain.id);

  @override
  void initState() {
    super.initState();
    _syncCachedStatus();
    DownloadService.instance.addListener(_onDownloadServiceUpdate);
    _checkDownloadStatus();
  }

  @override
  void didUpdateWidget(covariant MapMountainPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mountain.id != widget.mountain.id) {
      _syncCachedStatus();
    }
    _checkDownloadStatus();
  }

  @override
  void dispose() {
    DownloadService.instance.removeListener(_onDownloadServiceUpdate);
    super.dispose();
  }

  void _syncCachedStatus() {
    _isGpxDownloaded =
        GpxStorageService.isGpxDownloadedCached(widget.mountain.id) ??
        widget.mountain.isGpxReady;
  }

  void _onDownloadServiceUpdate() {
    if (mounted) {
      _checkDownloadStatus();
      setState(() {});
    }
  }

  Future<void> _checkDownloadStatus() async {
    final gpxDownloaded = await GpxStorageService.isGpxDownloaded(
      widget.mountain.id,
    );
    if (mounted) {
      setState(() {
        _isGpxDownloaded = gpxDownloaded || widget.mountain.isGpxReady;
      });
    }
  }

  Future<void> _handleOpenDetail() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailScreen(mountain: widget.mountain),
      ),
    );
    if (mounted) {
      await _checkDownloadStatus();
    }
  }

  Future<void> _downloadGpx() async {
    if (_isDownloading) return;

    try {
      Mountain fullMountain = widget.mountain;
      if (fullMountain.routes.isEmpty) {
        try {
          final detail = await SupabaseService.getMountainDetail(
            widget.mountain.id,
          );
          if (detail != null) {
            fullMountain = detail;
          }
        } catch (e) {
          debugPrint('Error fetching mountain detail before download: $e');
        }
      }

      final success = await DownloadService.instance.startGpxDownload(
        fullMountain,
      );
      if (success && mounted) {
        await _checkDownloadStatus();
        if (!mounted) return;
        AppSnackBar.showSuccess(
          context,
          'GPX ${widget.mountain.name} berhasil disimpan!',
        );
      } else if (!success && mounted) {
        final wasCancelled = DownloadService.instance.consumeWasCancelled(
          widget.mountain.id,
          DownloadType.gpx,
        );
        if (wasCancelled) {
          AppSnackBar.showInfo(
            context,
            'Unduhan GPX ${widget.mountain.name} dibatalkan',
          );
        } else {
          AppSnackBar.showError(
            context,
            'Gagal mengunduh GPX ${widget.mountain.name}',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final isMissingPlugin = e.toString().contains('MissingPluginException');
        final message = isMissingPlugin
            ? 'Plugin baru terpasang. Silakan Stop & Run ulang aplikasi.'
            : 'Gagal mengunduh GPX: $e';
        AppSnackBar.showError(context, message);
      }
    }
  }

  Widget _buildGlassActionButton({
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              splashColor: Colors.white.withValues(alpha: 0.15),
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.primary.withValues(alpha: 0.92),
                      const Color(0xFF1E523C).withValues(alpha: 0.78),
                      AppTheme.primary.withValues(alpha: 0.88),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton() {
    if (_isDownloading) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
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
                borderRadius: BorderRadius.circular(18),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  FractionallySizedBox(
                    widthFactor: _downloadProgress.clamp(0.06, 1.0),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Mengunduh GPX... ${(_downloadProgress * 100).toInt()}%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_isGpxDownloaded) {
      return _buildGlassActionButton(
        onTap: _handleOpenDetail,
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Lihat Jalur Pendakian',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      );
    }

    return _buildGlassActionButton(
      onTap: _downloadGpx,
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.file_download_outlined,
            color: Colors.white,
            size: 20,
          ),
          SizedBox(width: 8),
          Text(
            'Download Data GPX',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mountain = widget.mountain;

    return Container(
      key: const Key('maps_selected_mountain_card'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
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
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header: Nama Gunung, Lokasi & Tombol Tutup
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mountain.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.onSurface,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                color: AppTheme.primary,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  mountain.location.isNotEmpty
                                      ? mountain.location
                                      : mountain.province,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.onSurfaceVariant,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: widget.onClose,
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppTheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Metadata Telemetry (sama seperti MountainCard)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TelemetryItem(
                      label: 'ELEVASI',
                      value: '${mountain.elevation} mdpl',
                    ),
                    TelemetryItem(
                      label: 'TINGKAT KESULITAN',
                      value: mountain.difficultyText,
                    ),
                    TelemetryItem(
                      label: 'DURASI',
                      value: mountain.estimatedTime.isNotEmpty
                          ? mountain.estimatedTime
                          : '-',
                    ),
                  ],
                ),

                if (mountain.displayRoutes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppTheme.outlineVariant),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.alt_route_rounded,
                        size: 14,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${mountain.displayRoutes.length} Jalur Pendakian :',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: mountain.displayRoutes.map((routeStr) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                        child: Text(
                          routeStr,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.onSurface,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                const SizedBox(height: 14),
                _buildActionButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
