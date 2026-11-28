import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/request_attachment.dart';
import '../data/requests_repository.dart';

class AttachmentDraft {
  final files = <RequestAttachment>[];
  bool busy = false;
  bool required = false;
  bool loaded = false;
  String? get validationError => busy
      ? 'Wait for the file upload to finish.'
      : !loaded
          ? 'Attachment settings are unavailable. Please retry.'
          : required && files.isEmpty
              ? 'Add at least one attachment.'
              : null;
  List<String> get ids => files.map((file) => file.id).toList();
}

class RequestAttachmentsField extends StatefulWidget {
  const RequestAttachmentsField(
      {required this.draft,
      required this.kind,
      this.requiredOverride,
      super.key});
  final AttachmentDraft draft;
  final String kind;
  final bool? requiredOverride;
  @override
  State<RequestAttachmentsField> createState() =>
      _RequestAttachmentsFieldState();
}

class _RequestAttachmentsFieldState extends State<RequestAttachmentsField> {
  bool _started = false;
  String? _error;
  int get _maxMb => widget.kind == 'correction' ? 5 : 10;
  AttachmentDraft get draft => widget.draft;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _loadPolicy();
    }
  }

  Future<void> _loadPolicy() async {
    if (widget.requiredOverride != null) {
      draft.required = widget.requiredOverride!;
      draft.loaded = true;
      return;
    }
    try {
      final required = await context
          .read<RequestsRepository>()
          .attachmentRequired(widget.kind);
      if (!mounted) return;
      setState(() {
        draft.required = required;
        draft.loaded = true;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = failureMessage(apiFailureOf(error)));
    }
  }

  @override
  void didUpdateWidget(covariant RequestAttachmentsField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requiredOverride != null) {
      draft.required = widget.requiredOverride!;
      draft.loaded = true;
    }
  }

  Future<void> _add() async {
    final repository = context.read<RequestsRepository>();
    setState(() {
      draft.busy = true;
      _error = null;
    });
    try {
      final result = await openFiles(acceptedTypeGroups: [
        XTypeGroup(
          label: 'Images and documents',
          extensions: widget.kind == 'correction'
              ? ['jpg', 'jpeg', 'png', 'pdf', 'csv', 'xlsx']
              : [
                  'jpg',
                  'jpeg',
                  'png',
                  'pdf',
                  'csv',
                  'xlsx',
                  'xls',
                  'doc',
                  'docx',
                  'txt',
                  'ppt',
                  'pptx'
                ],
          uniformTypeIdentifiers: [
            'public.jpeg',
            'public.png',
            'com.adobe.pdf',
            'public.comma-separated-values-text',
            'org.openxmlformats.spreadsheetml.sheet',
            if (widget.kind != 'correction') ...[
              'com.microsoft.excel.xls',
              'com.microsoft.word.doc',
              'org.openxmlformats.wordprocessingml.document',
              'public.plain-text',
              'com.microsoft.powerpoint.ppt',
              'org.openxmlformats.presentationml.presentation',
            ],
          ],
        )
      ]);
      if (result.isEmpty || !mounted) return;
      if (draft.files.length + result.length > 5) {
        setState(() => _error = 'Choose up to 5 files.');
        return;
      }
      final sizes = await Future.wait(result.map((file) => file.length()));
      if (!mounted) return;
      if (sizes.any((size) => size == 0 || size > _maxMb * 1024 * 1024)) {
        setState(
            () => _error = 'Each file must be between 1 byte and $_maxMb MB.');
        return;
      }
      for (final file in result) {
        if (!mounted) return;
        final bytes = await file.readAsBytes();
        final uploaded = await repository.uploadAttachment(file.name, bytes);
        if (!mounted) return;
        setState(() => draft.files.add(uploaded));
      }
    } catch (error) {
      if (mounted) setState(() => _error = failureMessage(apiFailureOf(error)));
    } finally {
      draft.busy = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        Text(
            'Attachments${draft.loaded ? draft.required ? ' (required)' : ' (optional)' : ''}',
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Text('Up to 5 files · $_maxMb MB each',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        for (final file in draft.files)
          ListTile(
              contentPadding: EdgeInsets.zero,
              title:
                  Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(file.sizeLabel),
              trailing: IconButton(
                  tooltip: 'Remove ${file.name}',
                  onPressed: draft.busy
                      ? null
                      : () => setState(() => draft.files.remove(file)),
                  icon: const Icon(Icons.close))),
        if (_error != null) ...[
          Text(_error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 12),
        ],
        if (!draft.loaded && _error != null)
          TextButton(onPressed: _loadPolicy, child: const Text('Retry')),
        OutlinedButton.icon(
            onPressed: draft.loaded && !draft.busy && draft.files.length < 5
                ? _add
                : null,
            icon: draft.busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.attach_file),
            label: Text(draft.busy ? 'Uploading…' : 'Add attachment')),
      ]);
}

class RequestAttachmentList extends StatefulWidget {
  const RequestAttachmentList({required this.files, super.key});
  final List<RequestAttachment> files;
  @override
  State<RequestAttachmentList> createState() => _RequestAttachmentListState();
}

class _RequestAttachmentListState extends State<RequestAttachmentList> {
  String? _opening;
  Future<void> _open(RequestAttachment attachment) async {
    setState(() => _opening = attachment.id);
    try {
      final bytes = await context
          .read<RequestsRepository>()
          .downloadAttachment(attachment.id);
      final directory = await getTemporaryDirectory();
      final name = attachment.name.replaceAll(RegExp(r'[^a-zA-Z0-9._ -]'), '_');
      final folder =
          await Directory('${directory.path}/attachments/${attachment.id}')
              .create(recursive: true);
      final file =
          await File('${folder.path}/$name').writeAsBytes(bytes, flush: true);
      final result =
          await OpenFilex.open(file.path, type: attachment.contentType);
      if (result.type != ResultType.done && mounted) {
        showMessage(context, 'Install an app that can open this file type.');
      }
    } catch (error) {
      if (mounted) showMessage(context, failureMessage(apiFailureOf(error)));
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) => widget.files.isEmpty
      ? const SizedBox.shrink()
      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 16),
          Text('Attachments', style: Theme.of(context).textTheme.labelLarge),
          for (final file in widget.files)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.attach_file),
                title: Text(file.name,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(file.sizeLabel),
                trailing: _opening == file.id
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : null,
                onTap: _opening == null ? () => _open(file) : null),
        ]);
}
