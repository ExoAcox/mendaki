import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mendaki/core/services/download_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/screens/home_screen.dart';
import 'package:mendaki/screens/library_screen.dart';
import 'package:mendaki/screens/maps_screen.dart';
import 'package:mendaki/screens/more_screen.dart';
import 'package:mendaki/widgets/common/floating_nav_bar.dart';
import 'package:mendaki/widgets/map/map_mountain_preview_card.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;
  Mountain? _selectedMapMountain;
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  final GlobalKey<MapsScreenState> _mapsKey = GlobalKey<MapsScreenState>();
  final GlobalKey<LibraryScreenState> _libraryKey =
      GlobalKey<LibraryScreenState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    DownloadService.instance.blockedNotificationPrompt.addListener(
      _onBlockedNotificationPrompt,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DownloadService.instance.ensureNotificationPermission();
    });
  }

  @override
  void dispose() {
    DownloadService.instance.blockedNotificationPrompt.removeListener(
      _onBlockedNotificationPrompt,
    );
    super.dispose();
  }

  void _onBlockedNotificationPrompt() {
    if (!mounted || !DownloadService.instance.blockedNotificationPrompt.value) {
      return;
    }
    DownloadService.instance.blockedNotificationPrompt.value = false;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(
        alpha: context.appColors.isDark ? 0.55 : 0.25,
      ),
      builder: (dialogContext) {
        final colors = dialogContext.appColors;
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: colors.isDark ? 0.40 : 0.12,
                  ),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.08),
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
                      colors: colors.glassGradientColors,
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colors.isDark
                          ? colors.glassBorderColor
                          : Colors.white.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.notifications_off_rounded,
                              size: 18,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Notifikasi Diblokir',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(dialogContext).pop(),
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Izin notifikasi sedang nonaktif. Aktifkan di Pengaturan agar progres unduhan GPX dan peta terlihat.',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 13.5,
                          height: 1.45,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => Navigator.of(dialogContext).pop(),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: colors.glassSubtleFill,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: colors.isDark
                                        ? colors.glassSubtleBorder
                                        : Colors.white.withValues(alpha: 0.65),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    'Nanti',
                                    style: TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.primaryAction.withValues(
                                      alpha: 0.22,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(dialogContext).pop();
                                      DownloadService.instance
                                          .openNotificationSettings();
                                    },
                                    splashColor: Colors.white.withValues(
                                      alpha: 0.15,
                                    ),
                                    highlightColor: Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      height: 44,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            colors.primaryAction.withValues(
                                              alpha: 0.92,
                                            ),
                                            colors.primaryActionMid.withValues(
                                              alpha: 0.78,
                                            ),
                                            colors.primaryAction.withValues(
                                              alpha: 0.88,
                                            ),
                                          ],
                                          stops: const [0.0, 0.5, 1.0],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.45,
                                          ),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          'Buka Pengaturan',
                                          style: TextStyle(
                                            fontFamily: 'Plus Jakarta Sans',
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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

  void _onTabSelected(int index) {
    if (_currentIndex == index) return;

    final leavingMapsTab = _currentIndex == 1 && index != 1;

    if (index == 0) {
      _homeKey.currentState?.refreshDownloadedCount();
    } else if (index == 1) {
      _mapsKey.currentState?.refreshIfEmpty();
    } else if (index == 2) {
      _libraryKey.currentState?.refreshDownloadedMountains();
    }

    setState(() {
      _currentIndex = index;
    });

    if (leavingMapsTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapsKey.currentState?.resetCameraToDefault();
      });
    }
  }

  void _onSearchTap() {
    if (_currentIndex == 0) {
      _homeKey.currentState?.focusSearch();
    } else if (_currentIndex == 1) {
      _mapsKey.currentState?.focusSearch();
    } else if (_currentIndex == 2) {
      _libraryKey.currentState?.focusSearch();
    } else {
      _onTabSelected(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _homeKey.currentState?.focusSearch();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPopRoute = _currentIndex == 0;

    return PopScope(
      canPop: canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex == 1 && _selectedMapMountain != null) {
          _mapsKey.currentState?.clearSelection();
        } else if (_currentIndex != 0) {
          _onTabSelected(0);
        }
      },
      child: Scaffold(
        backgroundColor: context.appColors.surface,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                key: _homeKey,
                onOpenLibrary: () => _onTabSelected(2),
              ),
              MapsScreen(
                key: _mapsKey,
                loadOnInit: widget.initialIndex == 1,
                onMountainSelected: (mountain) {
                  setState(() {
                    _selectedMapMountain = mountain;
                  });
                },
              ),
              LibraryScreen(
                key: _libraryKey,
                showBackButton: false,
                onExploreTap: () => _onTabSelected(0),
              ),
              const MoreScreen(),
            ],
          ),

          // Floating Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingNavBar(
              currentIndex: _currentIndex,
              onTap: _onTabSelected,
              onSearchTap: _onSearchTap,
            ),
          ),

          // Selected Mountain Card on Maps tab (rendered above FloatingNavBar)
          if (_currentIndex == 1 && _selectedMapMountain != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: MapMountainPreviewCard(
                  mountain: _selectedMapMountain!,
                  onClose: () => _mapsKey.currentState?.clearSelection(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
