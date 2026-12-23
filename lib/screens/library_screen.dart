import 'package:flutter/material.dart';
import 'package:mendaki/core/services/gpx_storage_service.dart';
import 'package:mendaki/widgets/common/liquid_glass_button.dart';
import 'package:mendaki/core/services/mountain_sort_service.dart';
import 'package:mendaki/core/services/offline_map_service.dart';
import 'package:mendaki/core/services/storage_info_service.dart';
import 'package:mendaki/core/services/view_preference_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/screens/detail_screen.dart';
import 'package:mendaki/widgets/common/empty_mountain_view.dart';
import 'package:mendaki/widgets/home/home_app_bar.dart';
import 'package:mendaki/widgets/home/home_search_bar.dart';
import 'package:mendaki/widgets/common/mountain_card.dart';
import 'package:mendaki/widgets/common/mountain_card_compact.dart';
import 'package:mendaki/widgets/common/mountain_section_header.dart';
import 'package:mendaki/widgets/common/responsive_mountain_sliver.dart';
import 'package:mendaki/widgets/library/delete_mountain_dialog.dart';
import 'package:mendaki/widgets/library/delete_storage_dialog.dart';
import 'package:mendaki/widgets/library/offline_storage_bar.dart';

class LibraryScreen extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onExploreTap;

  const LibraryScreen({
    super.key,
    this.showBackButton = true,
    this.onExploreTap,
  });

  @override
  State<LibraryScreen> createState() => LibraryScreenState();
}

class LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<Mountain> _downloadedMountains = [];
  bool _isLoading = true;
  int _gpxBytes = 0;
  int _mapBytes = 0;
  int _imageBytes = 0;
  int? _availableBytes;
  String _viewMode = ViewPreferenceService.libraryViewModeCached;
  MountainSortOption _sortOption = MountainSortService.librarySortCached;

  void refreshDownloadedMountains() {
    _loadDownloadedMountains();
  }

  void focusSearch() {
    _searchFocusNode.requestFocus();
  }

  @override
  void initState() {
    super.initState();
    _loadViewPreference();
    _loadSortPreference();
    MountainSortService.librarySortNotifier.addListener(_onSortNotifierChanged);
    _loadDownloadedMountains();
  }

  void _onSortNotifierChanged() {
    final newSort = MountainSortService.librarySortNotifier.value;
    if (_sortOption != newSort && mounted) {
      setState(() {
        _sortOption = newSort;
      });
    }
  }

  Future<void> _loadViewPreference() async {
    final mode = await ViewPreferenceService.getLibraryViewMode();
    if (mounted && _viewMode != mode) {
      setState(() {
        _viewMode = mode;
      });
    }
  }

  Future<void> _loadSortPreference() async {
    final sort = await MountainSortService.getLibrarySort();
    if (mounted && _sortOption != sort) {
      setState(() {
        _sortOption = sort;
      });
    }
  }

  @override
  void dispose() {
    MountainSortService.librarySortNotifier.removeListener(_onSortNotifierChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadDownloadedMountains() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final list = await GpxStorageService.getDownloadedMountains(
        onlyFullyReady: true,
      );

      if (mounted) {
        setState(() {
          // Hanya menampilkan gunung yang kedua-duanya (isGpxReady dan isMapReady) ada
          _downloadedMountains = list
              .where((m) => m.isGpxReady && m.isMapReady)
              .toList();
          _isLoading = false;
        });
      }

      // Ambil metrik penyimpanan secara paralel di latar belakang tanpa menahan daftar gunung
      _loadStorageMetrics();
    } catch (e) {
      debugPrint('Error loading downloaded mountains: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadStorageMetrics() async {
    try {
      final gpxFuture = GpxStorageService.getTotalGpxSizeBytes();
      final mapFuture = OfflineMapService.getTotalOfflineMapsSizeBytes();
      final imageFuture = GpxStorageService.getTotalImagesSizeBytes();
      final diskFuture = StorageInfoService.getAvailableDiskSpaceBytes();

      final gpxBytes = await gpxFuture;
      final mapBytes = await mapFuture;
      final imageBytes = await imageFuture;
      final availableBytes = await diskFuture;

      if (mounted) {
        setState(() {
          _gpxBytes = gpxBytes;
          _mapBytes = mapBytes;
          _imageBytes = imageBytes;
          _availableBytes = availableBytes;
        });
      }
    } catch (e) {
      debugPrint('Error loading storage metrics: $e');
    }
  }

  List<Mountain> get _filteredMountains {
    final query = _searchController.text.trim().toLowerCase();
    List<Mountain> result = _downloadedMountains;
    if (query.isNotEmpty) {
      result = _downloadedMountains.where((m) {
        return m.name.toLowerCase().contains(query) ||
            m.location.toLowerCase().contains(query) ||
            m.province.toLowerCase().contains(query) ||
            m.cities.any((c) => c.toLowerCase().contains(query));
      }).toList();
    }
    return MountainSortService.sort(result, _sortOption);
  }

  Future<void> _handleDeleteMountain(Mountain mountain) async {
    final confirmed = await DeleteMountainDialog.show(context, mountain);

    if (confirmed == true) {
      await OfflineMapService.deleteOfflineMap(mountain.id);
      _loadDownloadedMountains();

      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          '${mountain.name} berhasil dihapus dari library',
        );
      }
    }
  }

  Future<void> _handleDeleteStorage() async {
    final result = await DeleteStorageFlow.show(
      context,
      gpxBytes: _gpxBytes,
      mapBytes: _mapBytes,
      imageBytes: _imageBytes,
    );

    if (result != null) {
      if (result.gpx) {
        await GpxStorageService.deleteAllGpxFiles();
      }
      if (result.maps) {
        await OfflineMapService.deleteAllOfflineMaps();
      }
      if (result.images) {
        await GpxStorageService.deleteAllImages();
      }

      await _loadDownloadedMountains();
      await _loadStorageMetrics();

      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          'Data offline terpilih berhasil dihapus',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final filtered = _filteredMountains;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: HomeAppBar(showBackButton: widget.showBackButton),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await _loadDownloadedMountains();
            await _loadStorageMetrics();
          },
          color: colors.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16.0, 6.0, 16.0, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const OfflineStorageNotice(),
                      const SizedBox(height: 12),

                      // Indikator ukuran penyimpanan offline (GPX, Map & Images)
                      OfflineStorageBar(
                        gpxBytes: _gpxBytes,
                        mapBytes: _mapBytes,
                        imageBytes: _imageBytes,
                        availableBytes: _availableBytes,
                        onDeletePressed: _handleDeleteStorage,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Search Bar + Sort & View Mode sticky
              SliverPersistentHeader(
                floating: true,
                delegate: _LibraryStickyHeaderDelegate(
                  height:
                      (!_isLoading &&
                          _downloadedMountains.isNotEmpty &&
                          filtered.isNotEmpty)
                      ? 107.0
                      : 62.0,
                  child: Container(
                    color: colors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HomeSearchBar(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            hintText: 'Cari gunung di library...',
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => setState(() {}),
                            onClear: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          ),
                          if (!_isLoading &&
                              _downloadedMountains.isNotEmpty &&
                              filtered.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            MountainSectionHeader(
                              count: filtered.length,
                              currentSort: _sortOption,
                              showRecentlySaved: true,
                              onSortChanged: (newSort) {
                                MountainSortService.setLibrarySort(newSort);
                              },
                              currentViewMode: _viewMode,
                              onViewModeChanged: (newMode) {
                                setState(() {
                                  _viewMode = newMode;
                                });
                                ViewPreferenceService.setLibraryViewMode(
                                  newMode,
                                );
                              },
                            ),
                            // const SizedBox(height: 12),
                          ] else
                            const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 3. Mountain card list atau empty state
              if (_isLoading)
                SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40.0),
                      child: CircularProgressIndicator(color: colors.primary),
                    ),
                  ),
                )
              else if (_downloadedMountains.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  sliver: SliverToBoxAdapter(
                    child: EmptyMountainView(
                      icon: Icons.folder_open_rounded,
                      title: 'Belum Ada Gunung Tersimpan',
                      message:
                          'Data offline gunung yang telah Anda unduh akan muncul di sini untuk diakses tanpa koneksi internet.',
                      action: _buildExploreButton(),
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  sliver: SliverToBoxAdapter(
                    child: EmptyMountainView(
                      title: 'Gunung Tidak Ditemukan',
                      message: 'Tidak ada gunung di library offline.',
                      action: _buildExploreButton(),
                    ),
                  ),
                )
              else ...[
                const SliverToBoxAdapter(child: SizedBox(height: 3)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  sliver: ResponsiveMountainSliver(
                    itemCount: filtered.length,
                    mainAxisSpacing:
                        _viewMode == ViewPreferenceService.viewModeCompact
                        ? 10
                        : 16,
                    crossAxisSpacing: 16,
                    itemBuilder: (context, index) {
                      final mountain = filtered[index];
                      if (_viewMode == ViewPreferenceService.viewModeCompact) {
                        return MountainCardCompact(
                          mountain: mountain,
                          onDetailTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    DetailScreen(mountain: mountain),
                              ),
                            );
                            _loadDownloadedMountains();
                          },
                          onDownloaded: _loadDownloadedMountains,
                          onDeleteTap: () => _handleDeleteMountain(mountain),
                        );
                      } else {
                        return MountainCard(
                          mountain: mountain,
                          onDetailTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    DetailScreen(mountain: mountain),
                              ),
                            );
                            _loadDownloadedMountains();
                          },
                          onDownloaded: _loadDownloadedMountains,
                          onDeleteTap: () => _handleDeleteMountain(mountain),
                        );
                      }
                    },
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExploreButton() {
    return LiquidGlassButton(
      label: 'Jelajahi Gunung',
      icon: Icons.explore_rounded,
      expanded: false,
      fontWeight: FontWeight.w600,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      onTap: () {
        if (widget.onExploreTap != null) {
          widget.onExploreTap!();
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
    );
  }
}

class _LibraryStickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  const _LibraryStickyHeaderDelegate({
    required this.height,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _LibraryStickyHeaderDelegate oldDelegate) {
    return height != oldDelegate.height || child != oldDelegate.child;
  }
}
