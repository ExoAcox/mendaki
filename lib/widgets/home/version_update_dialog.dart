import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mendaki/core/services/version_state_service.dart';
import 'package:mendaki/core/theme/app_snack_bar.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/app_version.dart';

class VersionUpdateDialog extends StatelessWidget {
  final AppVersion version;

  const VersionUpdateDialog({super.key, required this.version});

  /// Menampilkan dialog update secara modal
  static Future<void> show(BuildContext context, AppVersion version) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          PopScope(canPop: false, child: VersionUpdateDialog(version: version)),
    );
  }

  Future<void> _handleDismiss(BuildContext context) async {
    await VersionStateService.saveDismissState(version.id);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleUpdateTap(BuildContext context) async {
    final link = version.updateLink;
    if (link != null && link.trim().isNotEmpty) {
      final uri = Uri.tryParse(link.trim());
      if (uri != null) {
        try {
          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return;
        } catch (e) {
          debugPrint('Error launching update URL: $e');
        }
      }
    }

    if (context.mounted) {
      AppSnackBar.showInfo(
        context,
        'Tautan pembaruan belum tersedia saat ini.',
        duration: const Duration(seconds: 2),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final primaryColor = colors.primary;
    final actionColor = colors.primaryAction;

    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 96),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: colors.isDark ? 0.42 : 0.14,
                ),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: colors.isDark ? 0.24 : 0.05,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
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
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: colors.glassBorderColor,
                    width: 1.4,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Icon & Version Badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: primaryColor.withValues(alpha: 0.24),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.system_update_rounded,
                            color: primaryColor,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            version.title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    Divider(
                      height: 1,
                      color: colors.outlineVariant.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 14),

                    // Content / Changelog (Scrollable)
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: version.desc.trim().isNotEmpty
                            ? _HtmlContentView(htmlContent: version.desc)
                            : Text(
                                'Pembaruan aplikasi telah tersedia. Silakan perbarui aplikasi untuk menikmati fitur dan stabilitas terbaru.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Action Buttons
                    Row(
                      children: [
                        if (!version.forceUpdate) ...[
                          Expanded(
                            child: _buildLiquidGlassButton(
                              context,
                              label: 'Nanti Saja',
                              isPrimary: false,
                              primaryColor: primaryColor,
                              actionColor: actionColor,
                              onTap: () => _handleDismiss(context),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: _buildLiquidGlassButton(
                            context,
                            label: version.forceUpdate
                                ? 'Update Sekarang'
                                : 'Update',
                            isPrimary: true,
                            primaryColor: primaryColor,
                            actionColor: actionColor,
                            onTap: () => _handleUpdateTap(context),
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
      ),
    );
  }

  Widget _buildLiquidGlassButton(
    BuildContext context, {
    required String label,
    required bool isPrimary,
    required Color primaryColor,
    required Color actionColor,
    required VoidCallback onTap,
  }) {
    final colors = context.appColors;
    final borderRadius = BorderRadius.circular(14);

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: colors.isDark
                  ? (isPrimary ? 0.30 : 0.22)
                  : (isPrimary ? 0.10 : 0.05),
            ),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
          if (isPrimary)
            BoxShadow(
              color: actionColor.withValues(alpha: 0.22),
              blurRadius: 14,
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
                        actionColor.withValues(alpha: 0.92),
                        colors.primaryActionMid.withValues(alpha: 0.86),
                        actionColor.withValues(alpha: 0.95),
                      ]
                    : colors.isDark
                        ? [
                            const Color(0xFF1F2D28).withValues(alpha: 0.90),
                            const Color(0xFF15201C).withValues(alpha: 0.78),
                            const Color(0xFF1A2722).withValues(alpha: 0.86),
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
                    ? Colors.white.withValues(alpha: colors.isDark ? 0.20 : 0.35)
                    : primaryColor.withValues(alpha: colors.isDark ? 0.35 : 0.28),
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: borderRadius,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 12,
                  ),
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: isPrimary ? Colors.white : primaryColor,
                        fontWeight: isPrimary
                            ? FontWeight.w700
                            : FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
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

/// Widget parser ringan khusus konten HTML changelog/update
class _HtmlContentView extends StatelessWidget {
  final String htmlContent;

  const _HtmlContentView({required this.htmlContent});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final widgets = _parseHtmlToWidgets(htmlContent, colors);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  static List<Widget> _parseHtmlToWidgets(String rawHtml, AppPalette colors) {
    final widgets = <Widget>[];

    String clean = rawHtml.trim();
    if (clean.toLowerCase().startsWith('<p>')) {
      clean = clean.substring(3);
    }
    if (clean.toLowerCase().endsWith('</p>')) {
      clean = clean.substring(0, clean.length - 4);
    }
    clean = clean.trim();

    final ulRegex = RegExp(
      r'<ul>(.*?)</ul>',
      dotAll: true,
      caseSensitive: false,
    );
    int lastIndex = 0;

    for (final match in ulRegex.allMatches(clean)) {
      if (match.start > lastIndex) {
        final before = clean.substring(lastIndex, match.start).trim();
        _addTextBlocks(widgets, before, colors);
      }

      final ulContent = match.group(1) ?? '';
      // Memecah elemen <li> baik yang memiliki penutup </li> maupun yang tidak
      final rawItems = ulContent.split(
        RegExp(r'<li[^>]*>', caseSensitive: false),
      );
      final liItems = rawItems.skip(1);

      for (final rawLi in liItems) {
        final liText = rawLi
            .replaceAll(RegExp(r'</li>', caseSensitive: false), '')
            .trim();
        if (liText.isNotEmpty) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 7.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 6, right: 8),
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: _parseInlineSpans(
                          liText,
                          TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: colors.onSurfaceVariant,
                          ),
                          colors,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      }

      lastIndex = match.end;
    }

    if (lastIndex < clean.length) {
      final after = clean.substring(lastIndex).trim();
      _addTextBlocks(widgets, after, colors);
    }

    if (widgets.isEmpty && clean.isNotEmpty) {
      _addTextBlocks(widgets, clean, colors);
    }

    return widgets;
  }

  static void _addTextBlocks(
    List<Widget> widgets,
    String rawText,
    AppPalette colors,
  ) {
    // Pecah berdasarkan <br> untuk mempertahankan jarak baris vertikal (line break)
    final segments = rawText.split(RegExp(r'<br\s*/?>', caseSensitive: false));

    for (int i = 0; i < segments.length; i++) {
      final segment = segments[i].trim();

      if (segment.isNotEmpty) {
        final isHeader = RegExp(
          r'^<(strong|b|span)>.*?</(strong|b|span)>$',
          caseSensitive: false,
        ).hasMatch(segment);
        final cleanText = segment.replaceAll(RegExp(r'<[^>]*>'), '').trim();
        if (cleanText.isNotEmpty) {
          if (isHeader) {
            widgets.add(
              Padding(
                padding: const EdgeInsets.only(top: 8.0, bottom: 6.0),
                child: Text(
                  cleanText,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            );
          } else {
            widgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Text.rich(
                  TextSpan(
                    children: _parseInlineSpans(
                      segment,
                      TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: colors.onSurfaceVariant,
                      ),
                      colors,
                    ),
                  ),
                ),
              ),
            );
          }
        }
      }

      // Jika ada tag <br>, tambahkan jarak vertikal antar baris/seksi
      if (i < segments.length - 1) {
        widgets.add(const SizedBox(height: 12.0));
      }
    }
  }

  static List<InlineSpan> _parseInlineSpans(
    String text,
    TextStyle baseStyle,
    AppPalette colors,
  ) {
    final unescaped = text
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");

    final spans = <InlineSpan>[];
    final tagRegex = RegExp(
      r'<(strong|b|code|span)>(.*?)</\1>',
      dotAll: true,
      caseSensitive: false,
    );
    int lastIndex = 0;

    for (final match in tagRegex.allMatches(unescaped)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: unescaped.substring(lastIndex, match.start),
            style: baseStyle,
          ),
        );
      }

      final tag = match.group(1)?.toLowerCase();
      final content = match.group(2) ?? '';

      if (tag == 'strong' || tag == 'b') {
        spans.add(
          TextSpan(
            text: content,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
        );
      } else if (tag == 'code') {
        spans.add(
          TextSpan(
            text: ' $content ',
            style: baseStyle.copyWith(
              fontFamily: 'monospace',
              fontSize: (baseStyle.fontSize ?? 12.5) * 0.92,
              fontWeight: FontWeight.w600,
              color: colors.primary,
              backgroundColor: colors.surfaceContainerLow,
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: content, style: baseStyle));
      }

      lastIndex = match.end;
    }

    if (lastIndex < unescaped.length) {
      spans.add(
        TextSpan(text: unescaped.substring(lastIndex), style: baseStyle),
      );
    }

    return spans;
  }
}
