import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';

/// Bottom sheet form for creating/editing a workspace.
class WorkspaceForm extends ConsumerStatefulWidget {
  final Workspace? workspace;
  final bool isSecure;
  final String? workspaceType; // company, client, self_project

  const WorkspaceForm({
    super.key,
    this.workspace,
    this.isSecure = false,
    this.workspaceType,
  });

  @override
  ConsumerState<WorkspaceForm> createState() => _WorkspaceFormState();
}

class _WorkspaceFormState extends ConsumerState<WorkspaceForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  DateTime? _startDate;
  DateTime? _endDate;
  late String _type;

  bool get isEditing => widget.workspace != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.workspace?.name ?? '');
    _titleController = TextEditingController(text: widget.workspace?.title ?? '');
    _notesController = TextEditingController(text: widget.workspace?.notes ?? '');
    _startDate = widget.workspace?.startDate;
    _endDate = widget.workspace?.endDate;
    _type = widget.workspace?.type ?? widget.workspaceType ?? 'custom';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final date = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startDate : _endDate) ?? DateTime.now(),
      firstDate: DateTime(2020),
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
        if (isStart) {
          _startDate = date;
        } else {
          _endDate = date;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final db = ref.read(databaseProvider);

    if (isEditing) {
      await db.updateWorkspace(WorkspacesCompanion(
        id: Value(widget.workspace!.id),
        type: Value(_type),
        isSecure: Value(widget.isSecure),
        name: Value(_nameController.text.trim()),
        title: Value(_titleController.text.trim()),
        startDate: Value(_startDate),
        endDate: Value(_endDate),
        notes: Value(_notesController.text.trim()),
        createdAt: Value(widget.workspace!.createdAt),
      ));
    } else {
      await db.insertWorkspace(WorkspacesCompanion(
        type: Value(_type),
        isSecure: Value(widget.isSecure),
        name: Value(_nameController.text.trim()),
        title: Value(_titleController.text.trim()),
        startDate: Value(_startDate),
        endDate: Value(_endDate),
        notes: Value(_notesController.text.trim()),
      ));
    }

    if (mounted) Navigator.pop(context, true);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not set';
    return '${date.day}/${date.month}/${date.year}';
  }

  String get _typeLabel {
    switch (_type) {
      case 'company':
        return 'Company';
      case 'client':
        return 'Client';
      case 'self_project':
        return 'Self Project';
      default:
        return 'Workspace';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const BottomSheetHandle(),
              const SizedBox(height: 8),
              Text(
                isEditing ? 'Edit $_typeLabel' : 'New $_typeLabel',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),

              // Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name *',
                  hintText: 'Enter name',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              // Title
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Enter title (optional)',
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),

              // Dates
              Row(
                children: [
                  Expanded(
                    child: _DatePickerTile(
                      label: 'Start Date',
                      value: _formatDate(_startDate),
                      onTap: () => _pickDate(true),
                      onClear: _startDate != null
                          ? () => setState(() => _startDate = null)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DatePickerTile(
                      label: 'End Date',
                      value: _formatDate(_endDate),
                      onTap: () => _pickDate(false),
                      onClear: _endDate != null
                          ? () => setState(() => _endDate = null)
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Add notes (optional)',
                ),
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 24),

              // Save button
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
                  child: Text(isEditing ? 'Update' : 'Create'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DatePickerTile({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.mutedText,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
