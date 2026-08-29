import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/services/document_service.dart';
import '../../../core/theme/app_colors.dart';

final projectDocumentsProvider = StreamProvider.family<List<ProjectDocument>, int>((ref, projectId) {
  final db = ref.watch(databaseProvider);
  return db.watchDocumentsByProject(projectId);
});

class DocumentList extends ConsumerWidget {
  final int projectId;

  const DocumentList({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(projectDocumentsProvider(projectId));

    return docsAsync.when(
      data: (documents) {
        if (documents.isEmpty) {
          return const Center(
            child: Text(
              'No documents added yet.\nTap + to add one.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
          );
        }

        return ListView.builder(
          itemCount: documents.length,
          itemBuilder: (context, index) {
            final doc = documents[index];
            return _DocumentTile(document: doc);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _DocumentTile extends ConsumerWidget {
  final ProjectDocument document;

  const _DocumentTile({required this.document});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docService = ref.read(documentServiceProvider);

    return ListTile(
      leading: const Icon(Icons.insert_drive_file, color: AppColors.primaryAccent),
      title: Text(document.name),
      subtitle: Text(
        DateFormat.yMMMd().format(document.createdAt),
        style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
      ),
      onTap: () async {
        try {
          await docService.openDocument(document);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not open file: $e')),
            );
          }
        }
      },
      trailing: PopupMenuButton<String>(
        onSelected: (action) async {
          if (action == 'export') {
            try {
              await docService.exportDocument(document);
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error exporting file: $e')),
                );
              }
            }
          } else if (action == 'rename') {
            final nameController = TextEditingController(text: document.name);
            final newName = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Rename Document'),
                content: TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'Enter new name'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, nameController.text),
                    child: const Text('Save'),
                  ),
                ],
              ),
            );

            if (newName != null && newName.trim().isNotEmpty) {
              await docService.renameDocument(document, newName.trim());
            }
          } else if (action == 'delete') {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Delete Document'),
                content: const Text('Are you sure you want to delete this document?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            );

            if (confirm == true) {
              await docService.deleteDocument(document);
            }
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'rename',
            child: Text('Rename'),
          ),
          const PopupMenuItem(
            value: 'export',
            child: Text('Export / Share'),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
