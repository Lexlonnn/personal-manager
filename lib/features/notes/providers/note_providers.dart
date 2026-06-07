import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';

/// Notes in a project.
final notesByProjectProvider =
    StreamProvider.family<List<Note>, int>((ref, projectId) {
  final db = ref.watch(databaseProvider);
  return db.watchNotesByProject(projectId);
});
