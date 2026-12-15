import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/async/async_value.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/knect_duo_icon.dart';
import '../../../shared/widgets/knect_surface.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/documents_repository.dart';

/// Employee documents list (Screen 30).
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
      body: KnectPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const KnectTopBar(title: 'My documents'),
              Expanded(
                child: FutureBuilder<List<EmployeeDocumentSummary>>(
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
                    final docs =
                        snapshot.data ?? const <EmployeeDocumentSummary>[];
                    if (docs.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: _reload,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 19),
                          children: const [
                            KnectCard(
                              child: EmptyView(
                                icon: Icons.folder_open_outlined,
                                title: 'No documents yet',
                                message:
                                    'Documents shared by HR will appear here.',
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: _reload,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(19, 4, 19, 28),
                        children: [
                          KnectCard(
                            child: Column(
                              children: [
                                for (var i = 0; i < docs.length; i++) ...[
                                  if (i > 0)
                                    const Divider(indent: 16, endIndent: 16),
                                  Builder(
                                    builder: (context) {
                                      final doc = docs[i];
                                      final opening = _openingId == doc.id;
                                      return InkWell(
                                        onTap: () => _open(doc),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 15,
                                          ),
                                          child: Row(
                                            children: [
                                              const KnectDuoIcon(
                                                KnectDuoIconName.fileText,
                                                size: 34,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      doc.title,
                                                      style: theme
                                                          .textTheme.titleSmall,
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      '${doc.category} · v${doc.version}',
                                                      style: theme
                                                          .textTheme.bodySmall
                                                          ?.copyWith(
                                                        color: colors
                                                            .onSurfaceVariant,
                                                      ),
                                                    ),
                                                    if (doc.expiresAt !=
                                                        null) ...[
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'Expires ${doc.expiresAt}',
                                                        style: theme
                                                            .textTheme.bodySmall
                                                            ?.copyWith(
                                                          color: colors.error,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              opening
                                                  ? const SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                    )
                                                  : Icon(
                                                      Icons.download_outlined,
                                                      size: 20,
                                                      color: colors
                                                          .onSurfaceVariant,
                                                    ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
