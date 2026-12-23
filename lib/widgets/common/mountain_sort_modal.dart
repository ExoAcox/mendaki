import 'package:flutter/material.dart';
import 'package:mendaki/core/services/mountain_sort_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';

/// Modal dialog simpel untuk memilih kriteria pengurutan gunung
class MountainSortModal extends StatelessWidget {
  final MountainSortOption currentSort;
  final ValueChanged<MountainSortOption> onSortSelected;
  final bool showRecentlySaved;

  const MountainSortModal({
    super.key,
    required this.currentSort,
    required this.onSortSelected,
    this.showRecentlySaved = false,
  });

  static Future<void> show(
    BuildContext context, {
    required MountainSortOption currentSort,
    required ValueChanged<MountainSortOption> onSortSelected,
    bool showRecentlySaved = false,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => MountainSortModal(
        currentSort: currentSort,
        onSortSelected: onSortSelected,
        showRecentlySaved: showRecentlySaved,
      ),
    );
  }

  void _handleSelect(BuildContext context, MountainSortOption option) {
    onSortSelected(option);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isNonDefault = currentSort != MountainSortService.defaultSort;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: colors.surfaceContainerLowest,
      elevation: 10,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_vert_rounded,
                      size: 20,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Urutkan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    if (isNonDefault) ...[
                      GestureDetector(
                        key: const Key('sort_reset_button'),
                        onTap: () => _handleSelect(
                          context,
                          MountainSortService.defaultSort,
                        ),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            'Reset',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      behavior: HitTestBehavior.opaque,
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Divider(
                height: 1,
                thickness: 0.6,
                color: colors.outlineVariant.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 6),

              // Opsi pengurutan
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showRecentlySaved)
                        _buildTile(
                          context: context,
                          label: 'Baru Disimpan',
                          option: MountainSortOption.recentlySaved,
                          icon: Icons.history_rounded,
                        ),
                      _buildTile(
                        context: context,
                        label: 'Elevasi Tertinggi',
                        option: MountainSortOption.elevationDesc,
                        icon: Icons.filter_hdr_rounded,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Elevasi Terendah',
                        option: MountainSortOption.elevationAsc,
                        icon: Icons.terrain_rounded,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Nama Gunung (A - Z)',
                        option: MountainSortOption.alphabeticalAsc,
                        icon: Icons.sort_by_alpha_rounded,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Nama Gunung (Z - A)',
                        option: MountainSortOption.alphabeticalDesc,
                        icon: Icons.sort_by_alpha_rounded,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Estimasi Waktu Tercepat',
                        option: MountainSortOption.timeAsc,
                        icon: Icons.timer_outlined,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Estimasi Waktu Terlama',
                        option: MountainSortOption.timeDesc,
                        icon: Icons.timer_outlined,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Tingkat Kesulitan Tersulit',
                        option: MountainSortOption.difficultyDesc,
                        icon: Icons.directions_run,
                      ),
                      _buildTile(
                        context: context,
                        label: 'Tingkat Kesulitan Termudah',
                        option: MountainSortOption.difficultyAsc,
                        icon: Icons.directions_walk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile({
    required BuildContext context,
    required String label,
    required MountainSortOption option,
    required IconData icon,
  }) {
    final colors = context.appColors;
    final isSelected = currentSort == option;

    return Material(
      color: isSelected
          ? colors.primary.withValues(alpha: colors.isDark ? 0.16 : 0.08)
          : Colors.transparent,
      child: InkWell(
        key: Key('sort_option_${option.name}'),
        onTap: () => _handleSelect(context, option),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: isSelected ? colors.primary : colors.outline,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? colors.primary : colors.onSurface,
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_rounded,
                  size: 19,
                  color: colors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
