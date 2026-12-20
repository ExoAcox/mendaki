import 'package:flutter/material.dart';
import 'package:mendaki/core/services/supabase_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/widgets/home/announcement_modal.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int downloadedCount;
  final VoidCallback? onLibraryTap;
  final VoidCallback? onDownloadedTap;
  final bool isShowingDownloaded;
  final bool showLibraryIcon;
  final bool showBackButton;
  final VoidCallback? onBackTap;

  const HomeAppBar({
    super.key,
    this.downloadedCount = 0,
    this.onLibraryTap,
    this.onDownloadedTap,
    this.isShowingDownloaded = false,
    this.showLibraryIcon = false,
    this.showBackButton = false,
    this.onBackTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final effectiveOnTap = onLibraryTap ?? onDownloadedTap;
    final shouldShowAction = showLibraryIcon || isShowingDownloaded;

    return AppBar(
      titleSpacing: showBackButton ? 0 : 16,
      automaticallyImplyLeading: false,
      leading: showBackButton
          ? IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppTheme.onSurface,
              ),
              onPressed: onBackTap ?? () => Navigator.of(context).pop(),
            )
          : null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/mendaki_logo.png',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mendaki',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  color: AppTheme.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Navigasi & Peta Gunung Offline',
                style: TextStyle(
                  color: AppTheme.outline,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        const _NotificationButton(),
        if (shouldShowAction)
          Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: Tooltip(
                  message: 'Library Offline',
                  child: InkWell(
                    onTap: effectiveOnTap,
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isShowingDownloaded
                            ? const Color(0xFF0F5238)
                            : AppTheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isShowingDownloaded
                              ? const Color(0xFF89EDBA)
                              : downloadedCount > 0
                              ? AppTheme.primary.withValues(alpha: 0.25)
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isShowingDownloaded || downloadedCount > 0
                                ? Icons.offline_pin_rounded
                                : Icons.download_done_rounded,
                            color: isShowingDownloaded
                                ? const Color(0xFF89EDBA)
                                : AppTheme.primary,
                            size: 20,
                          ),
                          if (downloadedCount > 0) ...[
                            const SizedBox(width: 5),
                            Text(
                              '$downloadedCount',
                              style: TextStyle(
                                color: isShowingDownloaded
                                    ? const Color(0xFF89EDBA)
                                    : AppTheme.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _NotificationButton extends StatefulWidget {
  const _NotificationButton();

  @override
  State<_NotificationButton> createState() => _NotificationButtonState();
}

class _NotificationButtonState extends State<_NotificationButton> {
  bool _hasAnnouncements = false;

  @override
  void initState() {
    super.initState();
    _checkAnnouncements();
  }

  Future<void> _checkAnnouncements() async {
    try {
      final announcements = await SupabaseService.getAnnouncements();
      if (mounted) {
        setState(() {
          _hasAnnouncements = announcements.isNotEmpty;
        });
      }
    } catch (_) {
      // Abaikan jika gagal/offline
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Pengumuman',
      icon: Badge(
        isLabelVisible: _hasAnnouncements,
        backgroundColor: Colors.red,
        smallSize: 8,
        child: const Icon(
          Icons.notifications_outlined,
          color: AppTheme.onSurface,
        ),
      ),
      onPressed: () => showAnnouncementModal(context),
    );
  }
}
