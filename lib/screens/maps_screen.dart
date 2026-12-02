import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:mendaki/core/services/supabase_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/widgets/map/map_mountain_preview_card.dart';
import 'package:mendaki/widgets/map/map_mountain_tooltip.dart';
import 'package:mendaki/widgets/map/map_search_bar.dart';

class MapsScreen extends StatefulWidget {
  final List<Mountain>? initialMountains;
  final ValueChanged<Mountain?>? onMountainSelected;
  final bool loadOnInit;

  const MapsScreen({
    super.key,
    this.initialMountains,
    this.onMountainSelected,
    this.loadOnInit = true,
  });

  @override
  State<MapsScreen> createState() => MapsScreenState();
}

class MapsScreenState extends State<MapsScreen> {
  static const LatLng _indonesiaCenter = LatLng(-2.5, 117.2);
  static const double _indonesiaZoom = 3.5;
  static final LatLngBounds _indonesiaBounds = LatLngBounds(
    const LatLng(-12.0, 94.0),
    const LatLng(7.5, 142.0),
  );

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<Mountain> _mountains = [];
  String _searchQuery = '';
  bool _isLoading = true;
  Mountain? _selectedMountain;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    if (widget.initialMountains != null) {
      _mountains = _prepareMountains(widget.initialMountains!);
      _isLoading = false;
    } else if (widget.loadOnInit) {
      _loadMountains();
    } else {
      _isLoading = false;
    }
  }

  void _onSearchFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  List<Mountain> _prepareMountains(List<Mountain> list) {
    return list.where((m) => m.latitude != null && m.longitude != null).toList()
      ..sort((a, b) => a.elevation.compareTo(b.elevation));
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _mapController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<Mountain> get _filteredMountains {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _mountains;
    return _mountains.where((m) {
      return m.name.toLowerCase().contains(query) ||
          m.location.toLowerCase().contains(query) ||
          m.province.toLowerCase().contains(query);
    }).toList();
  }

  List<Mountain> get _predictiveSuggestions {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final matches = List<Mountain>.from(_filteredMountains)
      ..sort((a, b) {
        final aStarts = a.name.toLowerCase().startsWith(query) ? 0 : 1;
        final bStarts = b.name.toLowerCase().startsWith(query) ? 0 : 1;
        if (aStarts != bStarts) return aStarts.compareTo(bStarts);
        return b.elevation.compareTo(a.elevation);
      });
    return matches.take(5).toList();
  }

  Future<void> refreshIfEmpty() async {
    if (_mountains.isEmpty && !_isLoading) {
      await _loadMountains();
    }
  }

  Future<void> _loadMountains() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final list = await SupabaseService.getAllMountainsForMap();
      if (!mounted) return;
      setState(() {
        _mountains = _prepareMountains(list);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading mountains on MapsScreen: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void focusSearch() {
    _searchFocusNode.requestFocus();
  }

  void resetCameraToDefault() {
    _mapController.move(_indonesiaCenter, _indonesiaZoom);
  }

  void clearSelection() {
    _setSelectedMountain(null);
  }

  void _setSelectedMountain(Mountain? mountain) {
    setState(() {
      _selectedMountain = mountain;
    });
    widget.onMountainSelected?.call(mountain);
  }

  void _selectSuggestion(Mountain mountain) {
    _searchController.text = mountain.name;
    setState(() {
      _searchQuery = mountain.name;
    });
    _onMarkerTap(mountain);
  }

  void _onMarkerTap(Mountain mountain) {
    _searchFocusNode.unfocus();
    _setSelectedMountain(mountain);
    if (mountain.latitude != null && mountain.longitude != null) {
      final currentZoom = _mapController.camera.zoom;
      final targetZoom = currentZoom < 7.0 ? 7.5 : currentZoom;
      _mapController.move(
        LatLng(mountain.latitude!, mountain.longitude!),
        targetZoom,
        offset: const Offset(0, -80),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPopStandalone =
        widget.onMountainSelected != null || _selectedMountain == null;

    return PopScope(
      canPop: canPopStandalone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop &&
            widget.onMountainSelected == null &&
            _selectedMountain != null) {
          _setSelectedMountain(null);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        body: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _indonesiaCenter,
                initialZoom: _indonesiaZoom,
                minZoom: 3.5,
                maxZoom: 13,
                cameraConstraint: CameraConstraint.containCenter(
                  bounds: _indonesiaBounds,
                ),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onTap: (_, _) {
                  _searchFocusNode.unfocus();
                  if (_selectedMountain != null) {
                    _setSelectedMountain(null);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ayo.mendaki.bersama',
                ),
                MarkerLayer(
                  markers: [
                    ..._mountains
                        .where((m) => m.id != _selectedMountain?.id)
                        .map((m) => _buildMountainMarker(m, isSelected: false)),
                    ..._mountains
                        .where((m) => m.id != _selectedMountain?.id)
                        .map(_buildNameTooltipMarker),
                    if (_selectedMountain != null) ...[
                      _buildMountainMarker(
                        _selectedMountain!,
                        isSelected: true,
                      ),
                      _buildTooltipMarker(_selectedMountain!),
                    ],
                  ],
                ),
              ],
            ),

            // Centered Map Loading Spinner
            if (_isLoading)
              Center(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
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
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.5),
                              width: 1.2,
                            ),
                          ),
                          child: const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Top-right Small Color Info Button (placed before MapSearchBar so suggestions overlay cleanly)
            Positioned(
              top: 6,
              right: 16,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 66),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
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
                            key: const Key('map_color_info_button'),
                            onTap: _showColorInfoModal,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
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
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  width: 1.2,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 14,
                                    color: AppTheme.primary,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Informasi Warna',
                                    style: TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.onSurface,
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
                ),
              ),
            ),

            // Top Liquid Glass Search Bar
            Positioned(
              top: 0,
              left: 16,
              right: 16,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: MapSearchBar(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    isLoading: _isLoading,
                    mountainCount: _mountains.length,
                    suggestions: _predictiveSuggestions,
                    showSuggestions:
                        _searchFocusNode.hasFocus &&
                        _searchQuery.trim().isNotEmpty,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    onSubmitted: (_) {
                      final suggestions = _predictiveSuggestions;
                      if (suggestions.isNotEmpty) {
                        _selectSuggestion(suggestions.first);
                      } else {
                        _searchFocusNode.unfocus();
                      }
                    },
                    onSuggestionSelected: _selectSuggestion,
                    onClear: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  ),
                ),
              ),
            ),

            // Selected Mountain Card (standalone fallback when not hosted in MainScreen)
            if (widget.onMountainSelected == null && _selectedMountain != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: SafeArea(
                  top: false,
                  child: MapMountainPreviewCard(
                    mountain: _selectedMountain!,
                    onClose: () => _setSelectedMountain(null),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showColorInfoModal() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.08),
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
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.88),
                        Colors.white.withValues(alpha: 0.65),
                        Colors.white.withValues(alpha: 0.78),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Informasi Warna',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.onSurface,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(dialogContext).pop(),
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppTheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildColorInfoRow(
                        color: const Color(0xFF18181B),
                        title: 'Bukan Gunung Api Aktif',
                        subtitle: 'Gunung non-vulkanik atau dorman.',
                      ),
                      const SizedBox(height: 10),
                      _buildColorInfoRow(
                        color: AppTheme.primary,
                        title: 'Level I (Normal)',
                        subtitle: 'Aktivitas gunung api terpantau normal.',
                      ),
                      const SizedBox(height: 10),
                      _buildColorInfoRow(
                        color: const Color(0xFFF97316),
                        title: 'Level II (Waspada)',
                        subtitle:
                            'Peningkatan aktivitas vulkanik di atas normal.',
                      ),
                      const SizedBox(height: 10),
                      _buildColorInfoRow(
                        color: const Color(0xFFDC2626),
                        title: 'Level III (Siaga) / IV (Awas)',
                        subtitle:
                            'Aktivitas tinggi atau erupsi, patuhi radius aman.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildColorInfoRow({
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: const Icon(
            Icons.terrain_rounded,
            color: Colors.white,
            size: 12,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onSurface,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _markerColorForStatus(int status) {
    switch (status) {
      case 1:
        return AppTheme.primary;
      case 2:
        return const Color(0xFFF97316);
      case 3:
        return const Color(0xFFDC2626);
      case 0:
      default:
        return const Color(0xFF18181B);
    }
  }

  Marker _buildMountainMarker(Mountain mountain, {required bool isSelected}) {
    final markerColor = _markerColorForStatus(mountain.status);
    return Marker(
      point: LatLng(mountain.latitude!, mountain.longitude!),
      width: 30,
      height: 30,
      alignment: Alignment.center,
      child: GestureDetector(
        key: Key('map_mountain_marker_${mountain.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _onMarkerTap(mountain),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isSelected ? 22 : 20,
            height: isSelected ? 22 : 20,
            decoration: BoxDecoration(
              color: markerColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: isSelected ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: isSelected ? 6 : 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.terrain_rounded,
              color: Colors.white,
              size: isSelected ? 12 : 11,
            ),
          ),
        ),
      ),
    );
  }

  Marker _buildNameTooltipMarker(Mountain mountain) {
    return Marker(
      point: LatLng(mountain.latitude!, mountain.longitude!),
      width: 180,
      height: 44,
      alignment: Alignment.topCenter,
      child: MapMountainNameTooltip(
        mountain: mountain,
        onTap: () => _onMarkerTap(mountain),
      ),
    );
  }

  Marker _buildTooltipMarker(Mountain mountain) {
    return Marker(
      point: LatLng(mountain.latitude!, mountain.longitude!),
      width: 180,
      height: 160,
      alignment: Alignment.topCenter,
      child: MapMountainTooltip(mountain: mountain),
    );
  }
}
