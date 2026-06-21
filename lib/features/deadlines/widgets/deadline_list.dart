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
              onSnooze: () => _snoozeDeadline(context, ref, d),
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

  Future<void> _snoozeDeadline(
      BuildContext context, WidgetRef ref, Deadline deadline) async {
    if (!deadline.hasTime) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot snooze a deadline without a time.')),
      );
      return;
    }

    final notifService = ref.read(notificationServiceProvider);
    await notifService.snoozeDeadline(
      deadlineId: deadline.id,
      projectName: projectName,
      deadlineTitle: deadline.title,
      dueDate: deadline.deadlineDate,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Snoozed! You will be reminded 5 mins before.')),
      );
    }
  }
}

class _DeadlineTile extends ConsumerWidget {
  final Deadline deadline;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSnooze;

  const _DeadlineTile({
    required this.deadline,
    required this.onEdit,
    required this.onDelete,
    required this.onSnooze,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        leading: AppDateUtils.isOverdue(deadline.deadlineDate, hasTime: deadline.hasTime)
            ? IconButton(
                icon: const Icon(Icons.check_circle_outline_rounded,
                    color: AppColors.mutedText),
                onPressed: () async {
                  final db = ref.read(databaseProvider);
                  final notifService = ref.read(notificationServiceProvider);
                  await db.markDeadlineCompleted(deadline.id);
                  await notifService.cancelDeadlineNotifications(deadline.id);
                },
              )
            : const SizedBox(width: 48),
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DateChip(date: deadline.deadlineDate, hasTime: deadline.hasTime),
                if (deadline.hasTime)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.mutedText.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: AppColors.secondaryText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppDateUtils.formatTime(deadline.deadlineDate),
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  AppDateUtils.daysRemainingText(deadline.deadlineDate),
                  style: TextStyle(
                    color: AppDateUtils.isOverdue(deadline.deadlineDate, hasTime: deadline.hasTime)
                        ? AppColors.error
                        : AppColors.primaryAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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
            if (v == 'snooze') onSnooze();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            if (deadline.hasTime)
              const PopupMenuItem(value: 'snooze', child: Text('Remind 5m before')),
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
  bool _hasTime = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.deadline?.title ?? '');
    _descController =
        TextEditingController(text: widget.deadline?.description ?? '');
    _dueDate = widget.deadline?.deadlineDate;
    _hasTime = widget.deadline?.hasTime ?? false;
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
    if (date != null) {
      setState(() {
        if (_dueDate != null) {
          _dueDate = DateTime(
            date.year,
            date.month,
            date.day,
            _dueDate!.hour,
            _dueDate!.minute,
          );
        } else {
          _dueDate = date;
        }
      });
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _dueDate != null
          ? TimeOfDay.fromDateTime(_dueDate!)
          : TimeOfDay.now(),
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
    if (time != null) {
      setState(() {
        if (_dueDate != null) {
          _dueDate = DateTime(
            _dueDate!.year,
            _dueDate!.month,
            _dueDate!.day,
            time.hour,
            time.minute,
          );
        } else {
          final now = DateTime.now().add(const Duration(days: 1));
          _dueDate = DateTime(
            now.year,
            now.month,
            now.day,
            time.hour,
            time.minute,
          );
        }
        _hasTime = true;
      });
    }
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
          hasTime: Value(_hasTime),
        ),
      );
      await notifService.scheduleDeadlineNotifications(
        deadlineId: widget.deadline!.id,
        projectName: widget.projectName,
        deadlineTitle: _titleController.text.trim(),
        dueDate: _dueDate!,
        hasTime: _hasTime,
      );
    } else {
      final id = await db.insertDeadline(DeadlinesCompanion(
        projectId: Value(widget.projectId),
        title: Value(_titleController.text.trim()),
        description: Value(_descController.text.trim()),
        deadlineDate: Value(_dueDate!),
        hasTime: Value(_hasTime),
      ));
      await notifService.scheduleDeadlineNotifications(
        deadlineId: id,
        projectName: widget.projectName,
        deadlineTitle: _titleController.text.trim(),
        dueDate: _dueDate!,
        hasTime: _hasTime,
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
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event_rounded, size: 20, color: AppColors.mutedText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _dueDate != null ? AppDateUtils.formatFull(_dueDate!) : 'Date *',
                              style: TextStyle(
                                color: _dueDate != null ? AppColors.primaryText : AppColors.mutedText,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 20, color: AppColors.mutedText),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _hasTime && _dueDate != null ? AppDateUtils.formatTime(_dueDate!) : 'Time',
                              style: TextStyle(
                                color: _hasTime ? AppColors.primaryText : AppColors.mutedText,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_hasTime)
                            GestureDetector(
                              onTap: () => setState(() => _hasTime = false),
                              child: const Icon(Icons.close_rounded, size: 16, color: AppColors.mutedText),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
