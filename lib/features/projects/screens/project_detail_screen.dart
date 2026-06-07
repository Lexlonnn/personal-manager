import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../deadlines/widgets/deadline_list.dart';
import '../../notes/widgets/note_list.dart';
import '../../projects/providers/project_providers.dart';
import '../../projects/widgets/project_form.dart';
import '../../tasks/providers/task_providers.dart';
import '../../tasks/widgets/task_list.dart';

/// Project detail screen with Tasks / Deadlines / Notes tabs.
class ProjectDetailScreen extends ConsumerStatefulWidget {
  final int projectId;

  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectAsync = ref.watch(projectDetailProvider(widget.projectId));
    final completionAsync =
        ref.watch(completionPercentageProvider(widget.projectId));

    return projectAsync.when(
      data: (project) {
        final completion = completionAsync.value ?? 0.0;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(project.name, style: const TextStyle(fontSize: 17)),
                Text(
                  '${(completion * 100).round()}% complete',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => _handleMenuAction(v, project),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (project.status == 'active')
                    const PopupMenuItem(
                        value: 'complete', child: Text('Mark Completed'))
                  else
                    const PopupMenuItem(
                        value: 'active', child: Text('Mark Active')),
                ],
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Tasks'),
                Tab(text: 'Deadlines'),
                Tab(text: 'Notes'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              TaskList(projectId: widget.projectId),
              DeadlineList(
                projectId: widget.projectId,
                projectName: project.name,
              ),
              NoteList(projectId: widget.projectId),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _addForCurrentTab(project),
            child: const Icon(Icons.add_rounded),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
    );
  }

  void _addForCurrentTab(Project project) {
    switch (_tabController.index) {
      case 0:
        showTaskForm(context, widget.projectId);
        break;
      case 1:
        showDeadlineForm(context, widget.projectId, project.name);
        break;
      case 2:
        showNoteForm(context, widget.projectId);
        break;
    }
  }

  Future<void> _handleMenuAction(String action, Project project) async {
    final db = ref.read(databaseProvider);

    switch (action) {
      case 'edit':
        showAppBottomSheet(
          context,
          builder: (_) => ProjectForm(
            workspaceId: project.workspaceId,
            project: project,
          ),
        );
        break;
      case 'complete':
        await db.markProjectCompleted(project.id);
        ref.invalidate(projectDetailProvider(widget.projectId));
        break;
      case 'active':
        await db.markProjectActive(project.id);
        ref.invalidate(projectDetailProvider(widget.projectId));
        break;
    }
  }
}
