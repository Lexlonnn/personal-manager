import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/deadline_providers.dart';

/// Deadline list for a project.
class DeadlineList extends ConsumerWidget {
  final int projectId;
  final String projectName;

  const DeadlineList({
    super.key,
    required this.projectId,
    required this.projectName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deadlinesAsync = ref.watch(deadlinesByProjectProvider(projectId));

    return deadlinesAsync.when(
      data: (deadlines) {
        if (deadlines.isEmpty) {
          return const EmptyState(
            icon: Icons.event_rounded,
            title: 'No deadlines yet',
            subtitle: 'Add deadlines to track important dates',
          );
        }

        // Sort: overdue first, then by date
        final sorted = List<Deadline>.from(deadlines)
          ..sort((a, b) => a.deadlineDate.compareTo(b.deadlineDate));

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: sorted.length,
          itemBuilder: (context, index) {
            final d = sorted[index];
            return _DeadlineTile(
              deadline: d,
              onEdit: () => _editDeadline(context, ref, d),
              onDelete: () => _deleteDeadline(context, ref, d),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Future<void> _editDeadline(
      BuildContext context, WidgetRef ref, Deadline deadline) async {
    await showAppBottomSheet(
      context,
      builder: (_) => DeadlineForm(
        projectId: projectId,
        projectName: projectName,
        deadline: deadline,
      ),
    );
  }

  Future<void> _deleteDeadline(
      BuildContext context, WidgetRef ref, Deadline deadline) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Deadline',
      message: 'Are you sure you want to delete "${deadline.title}"?',
    );
    if (confirmed) {
      final db = ref.read(databaseProvider);
      final notifService = ref.read(notificationServiceProvider);
      await notifService.cancelDeadlineNotifications(deadline.id);
      await db.deleteDeadlineById(deadline.id);
    }
  }
}

class _DeadlineTile extends StatelessWidget {
  final Deadline deadline;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DeadlineTile({
    required this.deadline,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          deadline.title,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (deadline.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                deadline.description,
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                DateChip(date: deadline.deadlineDate),
                const SizedBox(width: 8),
                Text(
                  AppDateUtils.daysRemainingText(deadline.deadlineDate),
                  style: TextStyle(
                    color: AppDateUtils.isOverdue(deadline.deadlineDate)
                        ? AppColors.error
                        : AppColors.mutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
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

/// Deadline creation/edit form.
class DeadlineForm extends ConsumerStatefulWidget {
  final int projectId;
  final String projectName;
  final Deadline? deadline;

  const DeadlineForm({
    super.key,
    required this.projectId,
    required this.projectName,
    this.deadline,
  });

  @override
  ConsumerState<DeadlineForm> createState() => _DeadlineFormState();
}

class _DeadlineFormState extends ConsumerState<DeadlineForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  DateTime? _dueDate;

  bool get isEditing => widget.deadline != null;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.deadline?.title ?? '');
    _descController =
        TextEditingController(text: widget.deadline?.description ?? '');
    _dueDate = widget.deadline?.deadlineDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primaryAccent,
              surface: AppColors.secondarySurface,
              onSurface: AppColors.primaryText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) setState(() => _dueDate = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a due date')),
      );
      return;
    }

    final db = ref.read(databaseProvider);
    final notifService = ref.read(notificationServiceProvider);

    if (isEditing) {
      await db.updateDeadlineFields(
        widget.deadline!.id,
        DeadlinesCompanion(
          title: Value(_titleController.text.trim()),
          description: Value(_descController.text.trim()),
          deadlineDate: Value(_dueDate!),
        ),
      );
      await notifService.scheduleDeadlineNotifications(
        deadlineId: widget.deadline!.id,
        projectName: widget.projectName,
        deadlineTitle: _titleController.text.trim(),
        dueDate: _dueDate!,
      );
    } else {
      final id = await db.insertDeadline(DeadlinesCompanion(
        projectId: Value(widget.projectId),
        title: Value(_titleController.text.trim()),
        description: Value(_descController.text.trim()),
        deadlineDate: Value(_dueDate!),
      ));
      await notifService.scheduleDeadlineNotifications(
        deadlineId: id,
        projectName: widget.projectName,
        deadlineTitle: _titleController.text.trim(),
        dueDate: _dueDate!,
      );
    }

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
              isEditing ? 'Edit Deadline' : 'New Deadline',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'e.g., Prototype Submission',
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
                hintText: 'Optional description',
              ),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_rounded,
                        size: 20, color: AppColors.mutedText),
                    const SizedBox(width: 12),
                    Text(
                      _dueDate != null
                          ? AppDateUtils.formatFull(_dueDate!)
                          : 'Select due date *',
                      style: TextStyle(
                        color: _dueDate != null
                            ? AppColors.primaryText
                            : AppColors.mutedText,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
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
                child: Text(isEditing ? 'Update' : 'Add Deadline'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Public function to show deadline form.
Future<void> showDeadlineForm(
    BuildContext context, int projectId, String projectName,
    {Deadline? deadline}) async {
  await showAppBottomSheet(
    context,
    builder: (_) => DeadlineForm(
      projectId: projectId,
      projectName: projectName,
      deadline: deadline,
    ),
  );
}
