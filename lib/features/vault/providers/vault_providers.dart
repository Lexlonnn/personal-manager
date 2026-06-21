import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/services/encryption_service.dart';

class DecryptedVaultItem {
  final int id;
  final String type; // 'password' or 'identity'
  final String title;
  final String? data1; // Username / ID Number
  final String? data2; // Password / ""
  final String? notes;
  final DateTime createdAt;

  DecryptedVaultItem({
    required this.id,
    required this.type,
    required this.title,
    this.data1,
    this.data2,
    this.notes,
    required this.createdAt,
  });
}

final vaultItemsProvider = StreamProvider<List<DecryptedVaultItem>>((ref) {
  final db = ref.watch(databaseProvider);
  final encryption = EncryptionService.instance;

  return db.watchAllVaultItems().map((items) {
    return items.map((item) {
      return DecryptedVaultItem(
        id: item.id,
        type: item.type,
        title: item.title,
        data1: item.encryptedData1 != null
            ? encryption.decryptData(item.encryptedData1!)
            : null,
        data2: item.encryptedData2 != null
            ? encryption.decryptData(item.encryptedData2!)
            : null,
        notes: item.encryptedNotes != null
            ? encryption.decryptData(item.encryptedNotes!)
            : null,
        createdAt: item.createdAt,
      );
    }).toList();
  });
});
