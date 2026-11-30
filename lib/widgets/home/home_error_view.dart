import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';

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
                color: AppTheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 44, color: AppTheme.primary),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.onSurface,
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
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 13,
                  color: AppTheme.outline,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Button to Library (Primary Liquid Glass)
            _buildButton(
              key: const Key('home_error_library_button'),
              onTap: onOpenLibrary,
              icon: Icons.folder_special_rounded,
              label: downloadedCount > 0
                  ? 'Buka Library Offline ($downloadedCount)'
                  : 'Buka Library Offline',
              isPrimary: true,
            ),
            const SizedBox(height: 16),

            // Button to Retry (Secondary Liquid Glass)
            _buildButton(
              key: const Key('home_error_retry_button'),
              onTap: onRetry,
              icon: Icons.refresh_rounded,
              label: 'Coba Muat Ulang',
              isPrimary: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton({
    required Key key,
    required VoidCallback onTap,
    required IconData icon,
    required String label,
    required bool isPrimary,
  }) {
    final borderRadius = BorderRadius.circular(16);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isPrimary ? 0.10 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          if (isPrimary)
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isPrimary
                    ? [
                        AppTheme.primary.withValues(alpha: 0.92),
                        const Color(0xFF1B6B4A).withValues(alpha: 0.86),
                        AppTheme.primary.withValues(alpha: 0.95),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.90),
                        Colors.white.withValues(alpha: 0.70),
                        Colors.white.withValues(alpha: 0.84),
                      ],
                stops: const [0.0, 0.5, 1.0],
              ),
              borderRadius: borderRadius,
              border: Border.all(
                color: isPrimary
                    ? Colors.white.withValues(alpha: 0.35)
                    : AppTheme.primary.withValues(alpha: 0.28),
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: key,
                onTap: onTap,
                borderRadius: borderRadius,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: isPrimary ? Colors.white : AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 14,
                          fontWeight: isPrimary
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isPrimary ? Colors.white : AppTheme.primary,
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
    );
  }
}
