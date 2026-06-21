import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../providers/workspace_providers.dart';
import '../widgets/workspace_card.dart';
import '../widgets/workspace_form.dart';
import 'workspace_detail_screen.dart';

class SecureWorkspacesScreen extends ConsumerWidget {
  const SecureWorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secureWorkspacesAsync = ref.watch(secureWorkspacesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Workspaces'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddOptions(context, ref),
          ),
        ],
      ),
      body: secureWorkspacesAsync.when(
        data: (workspaces) {
          if (workspaces.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'No secure workspaces yet',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 80),
            itemCount: workspaces.length,
            itemBuilder: (context, index) {
              final w = workspaces[index];
              return FutureBuilder<int>(
                future: _getProjectCount(ref, w.id),
                builder: (context, snap) {
                  return WorkspaceCard(
                    workspace: w,
                    projectCount: snap.data ?? 0,
                    onTap: () => _openWorkspace(context, w),
                    onLongPress: () => _showWorkspaceOptions(context, ref, w),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showAddOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondarySurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.business_rounded, color: AppColors.primaryAccent),
              title: const Text('Company'),
              onTap: () {
                Navigator.pop(context);
                _handleAdd(context, ref, 'company');
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_rounded, color: AppColors.primaryAccent),
              title: const Text('Client'),
              onTap: () {
                Navigator.pop(context);
                _handleAdd(context, ref, 'client');
              },
            ),
            ListTile(
              leading: const Icon(Icons.rocket_launch_rounded, color: AppColors.primaryAccent),
              title: const Text('Self Project'),
              onTap: () {
                Navigator.pop(context);
                _handleAdd(context, ref, 'self_project');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handleAdd(BuildContext context, WidgetRef ref, String type) {
    showAppBottomSheet(
      context,
      builder: (_) => WorkspaceForm(
        isSecure: true,
        workspaceType: type,
      ),
    );
  }

  Future<int> _getProjectCount(WidgetRef ref, int workspaceId) async {
    final db = ref.read(databaseProvider);
    final projects = await (db.select(db.projects)
          ..where((p) => p.workspaceId.equals(workspaceId)))
        .get();
    return projects.length;
  }

  void _openWorkspace(BuildContext context, Workspace workspace) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkspaceDetailScreen(workspace: workspace),
      ),
    );
  }

  void _showWorkspaceOptions(
      BuildContext context, WidgetRef ref, Workspace workspace) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondarySurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                showAppBottomSheet(
                  context,
                  builder: (_) => WorkspaceForm(
                    workspace: workspace,
                    isSecure: workspace.isSecure,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded, color: AppColors.error),
              title: const Text('Delete', style: TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Delete Workspace',
                  message:
                      'Delete "${workspace.name}"? This will also delete all its projects, tasks, deadlines, and notes.',
                );
                if (confirmed) {
                  final db = ref.read(databaseProvider);
                  final projects = await (db.select(db.projects)
                        ..where((p) => p.workspaceId.equals(workspace.id)))
                      .get();
                  for (final p in projects) {
                    await (db.delete(db.tasks)
                          ..where((t) => t.projectId.equals(p.id)))
                        .go();
                    await (db.delete(db.deadlines)
                          ..where((d) => d.projectId.equals(p.id)))
                        .go();
                    await (db.delete(db.notes)
                          ..where((n) => n.projectId.equals(p.id)))
                        .go();
                  }
                  await (db.delete(db.projects)
                        ..where((p) => p.workspaceId.equals(workspace.id)))
                      .go();
                  await db.deleteWorkspaceById(workspace.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
