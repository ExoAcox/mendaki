import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/mountain.dart';
import 'package:mendaki/screens/home_screen.dart';
import 'package:mendaki/screens/library_screen.dart';
import 'package:mendaki/screens/maps_screen.dart';
import 'package:mendaki/screens/more_screen.dart';
import 'package:mendaki/widgets/home/floating_nav_bar.dart';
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
        backgroundColor: AppTheme.surface,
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
