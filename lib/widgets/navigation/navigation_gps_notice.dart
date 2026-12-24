import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';

enum NavigationGpsIssue {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
}

/// Banner status non-blocking saat GPS nonaktif atau izin lokasi ditolak
class NavigationGpsNotice extends StatelessWidget {
  final NavigationGpsIssue issue;
  final VoidCallback? onActionTap;

  const NavigationGpsNotice({
    super.key,
    required this.issue,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final String label;
    final String actionLabel;

    switch (issue) {
      case NavigationGpsIssue.serviceDisabled:
        icon = Icons.location_disabled_rounded;
        label = 'GPS nonaktif';
        actionLabel = 'Aktifkan';
      case NavigationGpsIssue.permissionDenied:
        icon = Icons.location_off_rounded;
        label = 'Izin lokasi ditolak';
        actionLabel = 'Izinkan';
      case NavigationGpsIssue.permissionDeniedForever:
        icon = Icons.location_off_rounded;
        label = 'Izin lokasi diblokir';
        actionLabel = 'Pengaturan';
    }

    return Align(
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.fromLTRB(14, 6, 7, 6),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFFFF8162).withValues(alpha: 0.35),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: const Color(0xFFFF8162),
              size: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onActionTap != null) ...[
              const SizedBox(width: 10),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('gps_issue_action_button'),
                  onTap: onActionTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8162).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFFF8162).withValues(alpha: 0.45),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      style: const TextStyle(
                        color: Color(0xFFFFB4A0),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Dialog Liquid Glass untuk mengarahkan pengguna ke Pengaturan GPS / Aplikasi
class NavigationGpsPermissionDialog extends StatelessWidget {
  final NavigationGpsIssue issue;
  final VoidCallback onOpenSettings;

  const NavigationGpsPermissionDialog({
    super.key,
    required this.issue,
    required this.onOpenSettings,
  });

  static Future<void> show(
    BuildContext context, {
    required NavigationGpsIssue issue,
    required VoidCallback onOpenSettings,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(
        alpha: context.appColors.isDark ? 0.55 : 0.25,
      ),
      builder: (_) => NavigationGpsPermissionDialog(
        issue: issue,
        onOpenSettings: onOpenSettings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isServiceDisabled = issue == NavigationGpsIssue.serviceDisabled;
    final title = isServiceDisabled ? 'GPS Nonaktif' : 'Izin Lokasi Diblokir';
    final body = isServiceDisabled
        ? 'Aktifkan layanan lokasi (GPS) di perangkat Anda agar posisi dan jejak pendakian dapat direkam.'
        : 'Izin lokasi ditolak secara permanen. Aktifkan izin lokasi di Pengaturan aplikasi agar Mendaki dapat melacak posisi Anda di jalur.';
    final icon = isServiceDisabled
        ? Icons.location_disabled_rounded
        : Icons.location_off_rounded;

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
                        child: Icon(icon, size: 18, color: colors.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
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
                    body,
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
                          onTap: () => Navigator.of(context).pop(),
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
                                  Navigator.of(context).pop();
                                  onOpenSettings();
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
  }
}

