import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';

/// Tasks in a project.
final tasksByProjectProvider =
    StreamProvider.family<List<Task>, int>((ref, projectId) {
  final db = ref.watch(databaseProvider);
  return db.watchTasksByProject(projectId);
});

/// Completion percentage for a project (0.0 to 1.0).
final completionPercentageProvider =
    FutureProvider.family<double, int>((ref, projectId) {
  final db = ref.watch(databaseProvider);
  return db.getCompletionPercentage(projectId);
});
