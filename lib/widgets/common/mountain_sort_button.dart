import 'package:flutter/material.dart';
import 'package:mendaki/core/services/mountain_sort_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'mountain_sort_modal.dart';

/// Reusable sort button yang diletakkan di samping kiri ViewModeToggle
class MountainSortButton extends StatelessWidget {
  final MountainSortOption currentSort;
  final ValueChanged<MountainSortOption> onSortChanged;
  final bool showRecentlySaved;

  const MountainSortButton({
    super.key,
    required this.currentSort,
    required this.onSortChanged,
    this.showRecentlySaved = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Tooltip(
      message: 'Urutkan: ${currentSort.label}',
      child: GestureDetector(
        key: const Key('mountain_sort_button'),
        onTap: () {
          MountainSortModal.show(
            context,
            currentSort: currentSort,
            onSortSelected: onSortChanged,
            showRecentlySaved: showRecentlySaved,
          );
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          width: 46,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.5),
              width: 0.8,
            ),
          ),
          child: Icon(
            Icons.swap_vert_rounded,
            size: 19,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
