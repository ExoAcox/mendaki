import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/widgets/common/liquid_glass_button.dart';

class HomeErrorView extends StatelessWidget {
  final bool isOffline;
  final int downloadedCount;
  final VoidCallback onOpenLibrary;
  final VoidCallback onRetry;
  final String? customMessage;

  const HomeErrorView({
    super.key,
    required this.isOffline,
    required this.downloadedCount,
    required this.onOpenLibrary,
    required this.onRetry,
    this.customMessage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final title = isOffline ? 'Tidak Ada Sinyal' : 'Gagal Memuat Data';

    final message =
        customMessage ??
        (isOffline
            ? 'Perangkat Anda sedang tidak terhubung ke sinyal atau internet. Anda tetap dapat mengakses peta dan rute yang telah diunduh di Library.'
            : 'Terjadi kendala saat mengambil data dari server. Silakan coba lagi atau buka data gunung yang telah tersimpan di Library offline.');

    final icon = isOffline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ambient icon badge
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.28),
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 44, color: colors.primary),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),

            // Description
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 13,
                  color: colors.outline,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Button to Library (Primary Liquid Glass)
            LiquidGlassButton(
              buttonKey: const Key('home_error_library_button'),
              onTap: onOpenLibrary,
              icon: Icons.folder_special_rounded,
              iconSize: 20,
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              label: downloadedCount > 0
                  ? 'Buka Library Offline ($downloadedCount)'
                  : 'Buka Library Offline',
              isPrimary: true,
            ),
            const SizedBox(height: 16),

            // Button to Retry (Secondary Liquid Glass)
            LiquidGlassButton(
              buttonKey: const Key('home_error_retry_button'),
              onTap: onRetry,
              icon: Icons.refresh_rounded,
              iconSize: 20,
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              label: 'Coba Muat Ulang',
              isPrimary: false,
            ),
          ],
        ),
      ),
    );
  }
}
