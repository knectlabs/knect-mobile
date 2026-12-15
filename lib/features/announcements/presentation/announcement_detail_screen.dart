import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../core/time/format.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/state_views.dart';
import '../../auth/application/auth_cubit.dart';
import '../data/announcements_repository.dart';

/// Full announcement: category, title, author + date, rich HTML body, and
/// attachments. Accepts an already loaded [announcement]; otherwise loads it by
/// [id] via the repository.
class AnnouncementDetailScreen extends StatefulWidget {
  const AnnouncementDetailScreen({this.announcement, this.id, super.key})
      : assert(announcement != null || id != null,
            'Provide an announcement or an id to load.');

  final Announcement? announcement;
  final String? id;

  @override
  State<AnnouncementDetailScreen> createState() =>
      _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState extends State<AnnouncementDetailScreen> {
  Announcement? _announcement;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _announcement = widget.announcement;
    if (_announcement == null) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result =
          await context.read<AnnouncementsRepository>().getOne(widget.id!);
      if (mounted) {
        setState(() {
          _announcement = result;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'This announcement could not be loaded.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcement = _announcement;
    return Scaffold(
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'Announcement'),
              Expanded(
                child: announcement != null
                    ? _AnnouncementBody(announcement: announcement)
                    : _loading
                        ? const Center(child: CircularProgressIndicator())
                        : ErrorView(
                            message:
                                _error ?? 'Something went wrong. Try again.',
                            onRetry: _load,
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementBody extends StatefulWidget {
  const _AnnouncementBody({required this.announcement});

  final Announcement announcement;

  @override
  State<_AnnouncementBody> createState() => _AnnouncementBodyState();
}

class _AnnouncementBodyState extends State<_AnnouncementBody> {
  String? _downloadingId;

  Future<void> _downloadAttachment(AnnouncementAttachment att) async {
    if (_downloadingId != null) return;
    final api = _findApiClient(context);
    if (api == null) {
      showMessage(context, 'Could not download attachment.');
      return;
    }
    setState(() => _downloadingId = att.id);
    try {
      final target = resolveApiFileUri(api, att.url);
      if (target == null) {
        throw StateError('Invalid attachment URL');
      }
      final response = await api.dio.get<List<int>>(
        target.toString(),
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data ?? const <int>[];
      final directory = await getTemporaryDirectory();
      final name = att.name.replaceAll(RegExp(r'[^a-zA-Z0-9._ -]'), '_');
      final folder =
          await Directory('${directory.path}/announcements/${att.id}')
              .create(recursive: true);
      final file =
          await File('${folder.path}/$name').writeAsBytes(bytes, flush: true);
      final result = await OpenFilex.open(file.path, type: att.contentType);
      if (result.type != ResultType.done && mounted) {
        showMessage(context, 'Install an app that can open this file type.');
      }
    } catch (error) {
      if (mounted) {
        showMessage(context, failureMessage(apiFailureOf(error)));
      }
    } finally {
      if (mounted) setState(() => _downloadingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tz = context.select(
      (AuthCubit auth) => auth.state.user?.organization.timezone,
    );
    final author = announcement.authorName;
    final primaryHex = _cssHex(colors.primary);
    final mutedHex = _cssHex(colors.onSurfaceVariant);
    final h2Size = (theme.textTheme.titleLarge?.fontSize ?? 20).round();
    final h3Size = (theme.textTheme.titleMedium?.fontSize ?? 16).round();

    final kickerText =
        '${announcementCategoryLabel(announcement.category).toUpperCase()} · '
        '${Clock.dayMonthYear(Clock.toZone(announcement.displayDate, tz)).toUpperCase()}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(19, 8, 19, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              kickerText,
              key: const Key('announcement.detail.kicker'),
              style: TextStyle(
                fontFamily: KnectTypography.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                height: 1.3,
                color: colors.primary,
              ),
            ),
            if (announcement.status != 'PUBLISHED')
              const StatusChip('Draft'),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          announcement.title,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            InitialsAvatar(name: author ?? 'Announcement', radius: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (author != null && author.isNotEmpty)
                    Text(
                      author,
                      style: theme.textTheme.titleSmall,
                    ),
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        Clock.date(Clock.toZone(announcement.displayDate, tz)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (announcement.editedAt != null) ...[
                        Text(
                          '·',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'Edited',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        KnectCard(
          padding: const EdgeInsets.all(17),
          child: HtmlWidget(
            announcement.body,
            textStyle: theme.textTheme.bodyMedium?.copyWith(height: 1.65),
            customStylesBuilder: (element) {
              return switch (element.localName) {
                'p' => {'margin': '0 0 12px 0'},
                'h2' => {
                    'font-size': '${h2Size}px',
                    'font-weight': '700',
                    'margin': '14px 0 8px 0',
                  },
                'h3' => {
                    'font-size': '${h3Size}px',
                    'font-weight': '700',
                    'margin': '12px 0 6px 0',
                  },
                'ul' || 'ol' => {
                    'margin': '8px 0 12px 0',
                    'padding-left': '20px',
                  },
                'li' => {'margin': '4px 0'},
                'blockquote' => {
                    'border-left': '3px solid $primaryHex',
                    'padding-left': '12px',
                    'margin': '12px 0',
                    'color': mutedHex,
                  },
                'a' => {
                    'color': primaryHex,
                    'text-decoration': 'underline',
                  },
                _ => null,
              };
            },
            customWidgetBuilder: (element) {
              if (element.localName == 'img') {
                return _AnnouncementInlineImage(
                  src: element.attributes['src'] ?? '',
                  alt: element.attributes['alt'],
                );
              }
              return null;
            },
            onTapUrl: (url) async {
              await _launchExternalUrl(url);
              return true;
            },
          ),
        ),
        if (announcement.attachments.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            'Attachments',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < announcement.attachments.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _AttachmentTile(
              attachment: announcement.attachments[i],
              downloading: _downloadingId == announcement.attachments[i].id,
              onTap: () => _downloadAttachment(announcement.attachments[i]),
            ),
          ],
        ],
      ],
    );
  }
}

class _AnnouncementInlineImage extends StatefulWidget {
  const _AnnouncementInlineImage({required this.src, this.alt});

  final String src;
  final String? alt;

  @override
  State<_AnnouncementInlineImage> createState() =>
      _AnnouncementInlineImageState();
}

class _AnnouncementInlineImageState extends State<_AnnouncementInlineImage> {
  Future<Uint8List?>? _bytesFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bytesFuture ??= _load();
  }

  @override
  void didUpdateWidget(_AnnouncementInlineImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.src != widget.src) {
      _bytesFuture = _load();
    }
  }

  Future<Uint8List?> _load() async {
    final api = _findApiClient(context);
    if (api == null) return null;
    final target = resolveApiFileUri(api, widget.src);
    if (target == null) return null;
    try {
      final response = await api.dio.get<List<int>>(
        target.toString(),
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) return null;
      return Uint8List.fromList(data);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: FutureBuilder<Uint8List?>(
        future: _bytesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(KnectRadius.field),
              ),
              child: const Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          final bytes = snapshot.data;
          if (bytes == null) {
            return _ImageErrorPlaceholder(alt: widget.alt);
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(KnectRadius.field),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: Image.memory(
                bytes,
                fit: BoxFit.scaleDown,
                errorBuilder: (_, __, ___) =>
                    _ImageErrorPlaceholder(alt: widget.alt),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ImageErrorPlaceholder extends StatelessWidget {
  const _ImageErrorPlaceholder({this.alt});

  final String? alt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = (alt != null && alt!.trim().isNotEmpty)
        ? alt!.trim()
        : 'Image could not be loaded';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(KnectRadius.field),
      ),
      child: Row(
        children: [
          Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.attachment,
    required this.downloading,
    required this.onTap,
  });

  final AnnouncementAttachment attachment;
  final bool downloading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(KnectRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(KnectRadius.control),
                ),
                child: Icon(
                  _attachmentIcon(attachment),
                  size: 20,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatFileSize(attachment.size),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              downloading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.download_outlined,
                      color: colors.primary,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _attachmentIcon(AnnouncementAttachment attachment) {
  final type = attachment.contentType.toLowerCase();
  final name = attachment.name.toLowerCase();
  if (type.contains('pdf') || name.endsWith('.pdf')) {
    return Icons.picture_as_pdf_outlined;
  }
  if (type.startsWith('image/') ||
      name.endsWith('.png') ||
      name.endsWith('.jpg') ||
      name.endsWith('.jpeg') ||
      name.endsWith('.webp')) {
    return Icons.image_outlined;
  }
  if (type.contains('spreadsheet') ||
      type.contains('excel') ||
      type.contains('csv') ||
      name.endsWith('.xls') ||
      name.endsWith('.xlsx') ||
      name.endsWith('.csv')) {
    return Icons.table_chart_outlined;
  }
  if (type.contains('presentation') ||
      type.contains('powerpoint') ||
      name.endsWith('.ppt') ||
      name.endsWith('.pptx')) {
    return Icons.slideshow_outlined;
  }
  if (type.contains('word') ||
      type.startsWith('text/') ||
      name.endsWith('.doc') ||
      name.endsWith('.docx') ||
      name.endsWith('.txt')) {
    return Icons.description_outlined;
  }
  return Icons.attach_file;
}

String _formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    final kb = bytes / 1024;
    return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
  }
  final mb = bytes / (1024 * 1024);
  return '${mb.toStringAsFixed(1)} MB';
}

ApiClient? _findApiClient(BuildContext context) {
  try {
    return context.read<ApiClient>();
  } catch (_) {}
  try {
    return context.read<AnnouncementsRepository>().api;
  } catch (_) {}
  return null;
}

String _cssHex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0')}';
}

Future<bool> _launchExternalUrl(String rawUrl) async {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null) return false;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'https' && scheme != 'mailto') return false;
  if (scheme == 'https' && uri.host.isEmpty) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
