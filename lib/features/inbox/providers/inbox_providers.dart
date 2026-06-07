import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';

/// All inbox items (newest first).
final inboxItemsProvider = StreamProvider<List<InboxItem>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllInboxItems();
});
