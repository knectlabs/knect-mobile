import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/documents_repository.dart';

class MyDocumentsScreen extends StatefulWidget {
  const MyDocumentsScreen({super.key});

  @override
  State<MyDocumentsScreen> createState() => _MyDocumentsScreenState();
}

class _MyDocumentsScreenState extends State<MyDocumentsScreen> {
  late Future<List<EmployeeDocumentSummary>> _future;
  String? _openingId;

  @override
  void initState() {
    super.initState();
    _future = context.read<DocumentsRepository>().myDocuments();
  }

  Future<void> _reload() async {
    final next = context.read<DocumentsRepository>().myDocuments();
    setState(() {
      _future = next;
    });
    await next;
  }

  Future<void> _open(EmployeeDocumentSummary doc) async {
    if (_openingId != null) return;
    setState(() => _openingId = doc.id);
    try {
      final bytes = await context
          .read<DocumentsRepository>()
          .downloadDocument(doc.attachmentId);
      final directory = await getTemporaryDirectory();
      final name = doc.fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._ -]'), '_');
      final folder =
          await Directory('${directory.path}/documents/${doc.attachmentId}')
              .create(recursive: true);
      final file =
          await File('${folder.path}/$name').writeAsBytes(bytes, flush: true);
      final result = await OpenFilex.open(file.path, type: doc.contentType);
      if (result.type != ResultType.done && mounted) {
        showMessage(context, 'Install an app that can open this file type.');
      }
    } catch (error) {
      if (mounted) {
        showMessage(context, failureMessage(apiFailureOf(error)));
      }
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('My documents')),
      body: FutureBuilder<List<EmployeeDocumentSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load documents.',
              onRetry: _reload,
            );
          }
          final docs = snapshot.data ?? const <EmployeeDocumentSummary>[];
          if (docs.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  EmptyView(
                    icon: Icons.folder_open_outlined,
                    title: 'No documents yet',
                    message: 'Documents shared by HR will appear here.',
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: KnectSpacing.page,
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final opening = _openingId == doc.id;
                return Card(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    onTap: () => _open(doc),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(KnectRadius.control),
                            ),
                            child: Icon(
                              Icons.description_outlined,
                              size: 20,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        doc.title,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.primaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'v${doc.version}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(color: colors.primary),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${doc.category} · ${doc.fileName}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant),
                                ),
                                if (doc.expiresAt != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Expires: ${doc.expiresAt}',
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(color: colors.error),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          opening
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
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
              },
            ),
          );
        },
      ),
    );
  }
}
