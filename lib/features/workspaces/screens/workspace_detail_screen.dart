import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../projects/providers/project_providers.dart';
import '../../projects/screens/project_detail_screen.dart';
import '../../projects/widgets/project_card.dart';
import '../../projects/widgets/project_form.dart';

/// Detail screen for a workspace showing its projects.
class WorkspaceDetailScreen extends ConsumerWidget {
  final Workspace workspace;

  const WorkspaceDetailScreen({super.key, required this.workspace});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeAsync = ref.watch(activeProjectsProvider(workspace.id));
    final completedAsync = ref.watch(completedProjectsProvider(workspace.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(workspace.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _addProject(context),
          ),
        ],
      ),
      body: ListView(
        children: [
          // Active Projects
          _sectionHeader(context, 'Active Projects'),
          activeAsync.when(
            data: (projects) {
              if (projects.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: EmptyState(
                    icon: Icons.work_outline_rounded,
                    title: 'No active projects',
                    subtitle: 'Tap + to create your first project',
                  ),
                );
              }
              return Column(
                children: projects.map((p) {
                  return FutureBuilder<double>(
                    future: ref.read(databaseProvider).getCompletionPercentage(p.id),
                    builder: (context, snap) {
                      return ProjectCard(
                        project: p,
                        completionPercentage: snap.data ?? 0.0,
                        onTap: () => _openProject(context, p),
                        onLongPress: () =>
                            _showProjectOptions(context, ref, p),
                      );
                    },
                  );
                }).toList(),
              );
            },
            loading: () => const Center(
                child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            )),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),

          const SizedBox(height: 16),

          // Completed Projects
          completedAsync.when(
            data: (projects) {
              if (projects.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader(context, 'Completed Projects'),
                  ...projects.map((p) {
                    return FutureBuilder<double>(
                      future: ref
                          .read(databaseProvider)
                          .getCompletionPercentage(p.id),
                      builder: (context, snap) {
                        return ProjectCard(
                          project: p,
                          completionPercentage: snap.data ?? 0.0,
                          onTap: () => _openProject(context, p),
                          onLongPress: () =>
                              _showProjectOptions(context, ref, p),
                        );
                      },
                    );
                  }),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 80),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addProject(context),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.mutedText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _addProject(BuildContext context) {
    showAppBottomSheet(
      context,
      builder: (_) => ProjectForm(workspaceId: workspace.id),
    );
  }

  void _openProject(BuildContext context, Project project) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectDetailScreen(projectId: project.id),
      ),
    );
  }

  void _showProjectOptions(
      BuildContext context, WidgetRef ref, Project project) {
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
                  builder: (_) => ProjectForm(
                    workspaceId: workspace.id,
                    project: project,
                  ),
                );
              },
            ),
            if (project.status == 'active')
              ListTile(
                leading: const Icon(Icons.check_circle_rounded,
                    color: AppColors.success),
                title: const Text('Mark Completed'),
                onTap: () async {
                  Navigator.pop(context);
                  await ref
                      .read(databaseProvider)
                      .markProjectCompleted(project.id);
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.replay_rounded,
                    color: AppColors.primaryAccent),
                title: const Text('Mark Active'),
                onTap: () async {
                  Navigator.pop(context);
                  await ref
                      .read(databaseProvider)
                      .markProjectActive(project.id);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_rounded, color: AppColors.error),
              title:
                  const Text('Delete', style: TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Delete Project',
                  message:
                      'Delete "${project.name}"? This will also delete all its tasks, deadlines, and notes.',
                );
                if (confirmed) {
                  final db = ref.read(databaseProvider);
                  await (db.delete(db.tasks)
                        ..where((t) => t.projectId.equals(project.id)))
                      .go();
                  await (db.delete(db.deadlines)
                        ..where((d) => d.projectId.equals(project.id)))
                      .go();
                  await (db.delete(db.notes)
                        ..where((n) => n.projectId.equals(project.id)))
                      .go();
                  await db.deleteProjectById(project.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
