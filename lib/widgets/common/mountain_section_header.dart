import 'package:flutter/material.dart';
import 'package:mendaki/core/services/mountain_sort_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/widgets/common/mountain_sort_button.dart';
import 'package:mendaki/widgets/common/view_mode_toggle.dart';

/// Baris header bagian atas daftar gunung di halaman Home dan Library
/// Menampilkan jumlah gunung tersedia, tombol sorting, dan tombol toggle view mode
class MountainSectionHeader extends StatelessWidget {
  final int count;
  final MountainSortOption currentSort;
  final ValueChanged<MountainSortOption> onSortChanged;
  final String currentViewMode;
  final ValueChanged<String> onViewModeChanged;
  final bool showRecentlySaved;

  const MountainSectionHeader({
    super.key,
    required this.count,
    required this.currentSort,
    required this.onSortChanged,
    required this.currentViewMode,
    required this.onViewModeChanged,
    this.showRecentlySaved = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          '$count Gunung Tersedia',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
            letterSpacing: -0.2,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MountainSortButton(
              currentSort: currentSort,
              onSortChanged: onSortChanged,
              showRecentlySaved: showRecentlySaved,
            ),
            const SizedBox(width: 8),
            ViewModeToggle(
              currentMode: currentViewMode,
              onModeChanged: onViewModeChanged,
            ),
          ],
        ),
      ],
    );
  }
}

