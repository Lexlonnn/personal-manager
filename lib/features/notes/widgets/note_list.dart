import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/note_providers.dart';

/// Note list for a project.
class NoteList extends ConsumerWidget {
  final int projectId;

  const NoteList({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesByProjectProvider(projectId));

    return notesAsync.when(
      data: (notes) {
        if (notes.isEmpty) {
          return const EmptyState(
            icon: Icons.note_alt_outlined,
            title: 'No notes yet',
            subtitle: 'Add notes to keep track of ideas',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: notes.length,
          itemBuilder: (context, index) {
            final note = notes[index];
            return _NoteTile(
              note: note,
              onTap: () => _editNote(context, ref, note),
              onDelete: () => _deleteNote(context, ref, note),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Future<void> _editNote(
      BuildContext context, WidgetRef ref, Note note) async {
    await showAppBottomSheet(
      context,
      builder: (_) => _NoteForm(projectId: projectId, note: note),
    );
  }

  Future<void> _deleteNote(
      BuildContext context, WidgetRef ref, Note note) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Note',
      message: 'Are you sure you want to delete this note?',
    );
    if (confirmed) {
      final db = ref.read(databaseProvider);
      await db.deleteNoteById(note.id);
    }
  }
}

class _NoteTile extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _NoteTile({
    required this.note,
    required this.onTap,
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
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.content,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 14,
                    height: 1.5,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppDateUtils.formatRelative(note.createdAt),
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11,
                      ),
                    ),
                    GestureDetector(
                      onTap: onDelete,
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteForm extends ConsumerStatefulWidget {
  final int projectId;
  final Note? note;

  const _NoteForm({required this.projectId, this.note});

  @override
  ConsumerState<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends ConsumerState<_NoteForm> {
  late final TextEditingController _contentController;
  bool get isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    _contentController =
        TextEditingController(text: widget.note?.content ?? '');
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) return;

    final db = ref.read(databaseProvider);

    if (isEditing) {
      await db.updateNoteFields(
        widget.note!.id,
        NotesCompanion(content: Value(content)),
      );
    } else {
      await db.insertNote(NotesCompanion(
        projectId: Value(widget.projectId),
        content: Value(content),
      ));
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BottomSheetHandle(),
          const SizedBox(height: 8),
          Text(
            isEditing ? 'Edit Note' : 'New Note',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _contentController,
            decoration: const InputDecoration(
              hintText: 'Write your note...',
              border: InputBorder.none,
            ),
            maxLines: 8,
            minLines: 4,
            textCapitalization: TextCapitalization.sentences,
            autofocus: true,
          ),
          const SizedBox(height: 16),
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
              child: Text(isEditing ? 'Update' : 'Add Note'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Public function to show note form.
Future<void> showNoteForm(BuildContext context, int projectId,
    {Note? note}) async {
  await showAppBottomSheet(
    context,
    builder: (_) => _NoteForm(projectId: projectId, note: note),
  );
}
