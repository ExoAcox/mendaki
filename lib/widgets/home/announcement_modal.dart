import 'package:flutter/material.dart';
import 'package:mendaki/core/services/supabase_service.dart';
import 'package:mendaki/core/theme/app_theme.dart';
import 'package:mendaki/models/announcement.dart';

Future<void> showAnnouncementModal(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: dialogContext.appColors.surfaceContainerLowest,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: const _AnnouncementModalContent(),
    ),
  );
}

class _AnnouncementModalContent extends StatefulWidget {
  const _AnnouncementModalContent();

  @override
  State<_AnnouncementModalContent> createState() =>
      _AnnouncementModalContentState();
}

class _AnnouncementModalContentState extends State<_AnnouncementModalContent> {
  late Future<List<Announcement>> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _announcementsFuture = SupabaseService.getAnnouncements();
  }

  void _retry() {
    setState(() {
      _announcementsFuture = SupabaseService.getAnnouncements();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final maxHeight = MediaQuery.of(context).size.height * 0.7;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_rounded,
                  color: colors.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pengumuman',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: colors.outline,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.45)),
          FutureBuilder<List<Announcement>>(
            future: _announcementsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: colors.primary),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 40,
                        color: colors.outline,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Gagal memuat pengumuman.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                );
              }

              final announcements = snapshot.data ?? [];
              if (announcements.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 40,
                        color: colors.outline,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada pengumuman.',
                        style: TextStyle(fontSize: 14, color: colors.outline),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                itemCount: announcements.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = announcements[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.outline.withValues(alpha: 0.15),
                      ),
                    ),
                    child: _RichAnnouncementText(
                      item.message,
                      baseStyle: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: colors.onSurface,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RichAnnouncementText extends StatelessWidget {
  final String text;
  final TextStyle baseStyle;

  const _RichAnnouncementText(this.text, {required this.baseStyle});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(style: baseStyle, children: _parseHtmlSpans(text, baseStyle)),
    );
  }

  static List<InlineSpan> _parseHtmlSpans(String input, TextStyle baseStyle) {
    final normalized = input.replaceAll(
      RegExp(r'<br\s*/?>', caseSensitive: false),
      '\n',
    );
    final tagRegex = RegExp(
      r'<(/?)(b|strong|i|em|u)\s*>',
      caseSensitive: false,
    );

    final spans = <InlineSpan>[];
    final styleStack = <TextStyle>[baseStyle];
    int lastIndex = 0;

    for (final match in tagRegex.allMatches(normalized)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: normalized.substring(lastIndex, match.start),
            style: styleStack.last,
          ),
        );
      }

      final isClosing = match.group(1) == '/';
      final tag = match.group(2)!.toLowerCase();

      if (isClosing) {
        if (styleStack.length > 1) {
          styleStack.removeLast();
        }
      } else {
        final current = styleStack.last;
        final nextStyle = switch (tag) {
          'b' || 'strong' => current.copyWith(fontWeight: FontWeight.w700),
          'i' || 'em' => current.copyWith(fontStyle: FontStyle.italic),
          'u' => current.copyWith(
            decoration: current.decoration == null
                ? TextDecoration.underline
                : TextDecoration.combine([
                    current.decoration!,
                    TextDecoration.underline,
                  ]),
          ),
          _ => current,
        };
        styleStack.add(nextStyle);
      }

      lastIndex = match.end;
    }

    if (lastIndex < normalized.length) {
      spans.add(
        TextSpan(text: normalized.substring(lastIndex), style: styleStack.last),
      );
    }

    return spans;
  }
}
