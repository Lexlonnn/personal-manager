import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/services/encryption_service.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../providers/vault_providers.dart';

void showVaultItemForm(BuildContext context, WidgetRef ref, [DecryptedVaultItem? item]) {
  showAppBottomSheet(
    context,
    builder: (context) => VaultItemForm(item: item),
  );
}

class VaultItemForm extends ConsumerStatefulWidget {
  final DecryptedVaultItem? item;

  const VaultItemForm({super.key, this.item});

  @override
  ConsumerState<VaultItemForm> createState() => _VaultItemFormState();
}

class _VaultItemFormState extends ConsumerState<VaultItemForm> {
  final _titleController = TextEditingController();
  final _data1Controller = TextEditingController();
  final _data2Controller = TextEditingController();
  final _notesController = TextEditingController();

  String _type = 'password';

  @override
  void initState() {
    super.initState();
    if (widget.item != null) {
      _titleController.text = widget.item!.title;
      _data1Controller.text = widget.item!.data1 ?? '';
      _data2Controller.text = widget.item!.data2 ?? '';
      _notesController.text = widget.item!.notes ?? '';
      _type = widget.item!.type;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _data1Controller.dispose();
    _data2Controller.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final data1 = _data1Controller.text.trim();
    final data2 = _data2Controller.text.trim();
    final notes = _notesController.text.trim();

    final enc = EncryptionService.instance;
    final db = ref.read(databaseProvider);

    final encData1 = data1.isNotEmpty ? enc.encryptData(data1) : null;
    final encData2 = data2.isNotEmpty ? enc.encryptData(data2) : null;
    final encNotes = notes.isNotEmpty ? enc.encryptData(notes) : null;

    if (widget.item == null) {
      await db.insertVaultItem(VaultItemsCompanion.insert(
        type: _type,
        title: title,
        encryptedData1: drift.Value(encData1),
        encryptedData2: drift.Value(encData2),
        encryptedNotes: drift.Value(encNotes),
      ));
    } else {
      await db.updateVaultItem(VaultItemsCompanion(
        id: drift.Value(widget.item!.id),
        type: drift.Value(_type),
        title: drift.Value(title),
        encryptedData1: drift.Value(encData1),
        encryptedData2: drift.Value(encData2),
        encryptedNotes: drift.Value(encNotes),
      ));
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isPassword = _type == 'password';

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BottomSheetHandle(),
          Text(
            widget.item == null ? 'New Vault Item' : 'Edit Vault Item',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'password', label: Text('Password'), icon: Icon(Icons.password_rounded)),
              ButtonSegment(value: 'identity', label: Text('Identity'), icon: Icon(Icons.badge_rounded)),
            ],
            selected: {_type},
            onSelectionChanged: (val) {
              setState(() => _type = val.first);
            },
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Title (e.g. Netflix, PAN Card)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _data1Controller,
            decoration: InputDecoration(
              labelText: isPassword ? 'Username / Email' : 'ID Number',
            ),
          ),
          const SizedBox(height: 12),
          if (isPassword) ...[
            TextField(
              controller: _data2Controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _notesController,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(
              labelText: 'Additional Notes',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.lock_rounded),
            label: const Text('Save Securely'),
          ),
        ],
      ),
    );
  }
}
