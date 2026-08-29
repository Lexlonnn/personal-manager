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
import '../widgets/document_list.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../../core/services/document_service.dart';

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
          floatingActionButton: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FloatingActionButton.small(
                heroTag: 'docs_fab',
                onPressed: () {
                  showAppBottomSheet(
                    context,
                    builder: (context) => SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: Column(
                        children: [
                          AppBar(
                            title: const Text('Documents'),
                            automaticallyImplyLeading: false,
                            actions: [
                              IconButton(
                                icon: const Icon(Icons.add),
                                onPressed: () {
                                  Navigator.pop(context);
                                  _pickAndAddDocument();
                                },
                              )
                            ],
                          ),
                          Expanded(
                            child: DocumentList(projectId: widget.projectId),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Icon(Icons.folder),
              ),
              const SizedBox(width: 16),
              FloatingActionButton(
                heroTag: 'main_fab',
                onPressed: () => _addForCurrentTab(project),
                child: const Icon(Icons.add_rounded),
              ),
            ],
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

  Future<void> _pickAndAddDocument() async {
    try {
      final result = await FilePicker.pickFiles(allowMultiple: true);
      if (result != null && result.files.isNotEmpty) {
        final docService = ref.read(documentServiceProvider);
        
        // Ensure user is aware that the file will be linked as a reference
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(result.files.length == 1 ? 'Add Document Reference' : 'Add Document References'),
            content: Text('This will link the selected ${result.files.length == 1 ? 'file' : 'files'} to your project. Renaming ${result.files.length == 1 ? 'it' : 'them'} here will also rename the actual ${result.files.length == 1 ? 'file' : 'files'} on your device. Continue?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(result.files.length == 1 ? 'Add File Link' : 'Add File Links'),
              ),
            ],
          ),
        );

        if (confirm == true) {
          for (final f in result.files) {
            if (f.path != null) {
              await docService.addDocument(File(f.path!), widget.projectId);
            }
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${result.files.length} document(s) added successfully')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding document: $e')),
        );
      }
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
