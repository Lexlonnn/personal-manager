import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/task_providers.dart';

/// Task list with checkboxes for a project.
class TaskList extends ConsumerWidget {
  final int projectId;

  const TaskList({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksByProjectProvider(projectId));

    return tasksAsync.when(
      data: (tasks) {
        if (tasks.isEmpty) {
          return const EmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'No tasks yet',
            subtitle: 'Add your first task to get started',
          );
        }

        final pending = tasks.where((t) => t.status == 'pending').toList();
        final completed = tasks.where((t) => t.status == 'completed').toList();

        final items = <Widget>[];
        if (pending.isNotEmpty) {
          items.add(_sectionHeader(context, 'Pending', pending.length));
          items.addAll(pending.map((t) => _TaskTile(
                task: t,
                onToggle: () => _toggleTask(ref, t),
                onEdit: () => _editTask(context, ref, t),
                onDelete: () => _deleteTask(context, ref, t),
              )));
        }
        if (completed.isNotEmpty) {
          items.add(_sectionHeader(context, 'Completed', completed.length));
          items.addAll(completed.map((t) => _TaskTile(
                task: t,
                onToggle: () => _toggleTask(ref, t),
                onEdit: () => _editTask(context, ref, t),
                onDelete: () => _deleteTask(context, ref, t),
              )));
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: items.length,
          itemBuilder: (context, index) => items[index],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        '$title ($count)',
        style: TextStyle(
          color: AppColors.mutedText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Future<void> _toggleTask(WidgetRef ref, Task task) async {
    final db = ref.read(databaseProvider);
    final newStatus = task.status == 'pending' ? 'completed' : 'pending';
    await db.toggleTaskStatus(task.id, newStatus);
    ref.invalidate(completionPercentageProvider(projectId));
  }

  Future<void> _editTask(BuildContext context, WidgetRef ref, Task task) async {
    await showAppBottomSheet(
      context,
      builder: (_) => _TaskForm(projectId: projectId, task: task),
    );
  }

  Future<void> _deleteTask(
      BuildContext context, WidgetRef ref, Task task) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Task',
      message: 'Are you sure you want to delete "${task.title}"?',
    );
    if (confirmed) {
      final db = ref.read(databaseProvider);
      await db.deleteTaskById(task.id);
      ref.invalidate(completionPercentageProvider(projectId));
    }
  }
}

class _TaskTile extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TaskTile({
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = task.status == 'completed';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: GestureDetector(
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone
                  ? AppColors.primaryAccent
                  : Colors.transparent,
              border: Border.all(
                color: isDone ? AppColors.primaryAccent : AppColors.mutedText,
                width: 2,
              ),
            ),
            child: isDone
                ? const Icon(Icons.check_rounded,
                    size: 14, color: Colors.white)
                : null,
          ),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            color: isDone ? AppColors.mutedText : AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            decoration: isDone ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: task.description.isNotEmpty
            ? Text(
                task.description,
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded,
              size: 18, color: AppColors.mutedText),
          onSelected: (v) {
            if (v == 'edit') onEdit();
            if (v == 'delete') onDelete();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
      ),
    );
  }
}

/// Bottom sheet form for creating/editing a task.
class _TaskForm extends ConsumerStatefulWidget {
  final int projectId;
  final Task? task;

  const _TaskForm({required this.projectId, this.task});

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;

  bool get isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descController =
        TextEditingController(text: widget.task?.description ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final db = ref.read(databaseProvider);

    if (isEditing) {
      await db.updateTaskFields(
        widget.task!.id,
        TasksCompanion(
          title: Value(_titleController.text.trim()),
          description: Value(_descController.text.trim()),
        ),
      );
    } else {
      await db.insertTask(TasksCompanion(
        projectId: Value(widget.projectId),
        title: Value(_titleController.text.trim()),
        description: Value(_descController.text.trim()),
      ));
    }

    ref.invalidate(completionPercentageProvider(widget.projectId));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BottomSheetHandle(),
            const SizedBox(height: 8),
            Text(
              isEditing ? 'Edit Task' : 'New Task',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'Enter task title',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
              textCapitalization: TextCapitalization.sentences,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Enter description (optional)',
              ),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(isEditing ? 'Update' : 'Add Task'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Public function to show the task creation form.
Future<void> showTaskForm(BuildContext context, int projectId,
    {Task? task}) async {
  await showAppBottomSheet(
    context,
    builder: (_) => _TaskForm(projectId: projectId, task: task),
  );
}
