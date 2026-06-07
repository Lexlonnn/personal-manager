import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';

/// Deadlines in a project.
final deadlinesByProjectProvider =
    StreamProvider.family<List<Deadline>, int>((ref, projectId) {
  final db = ref.watch(databaseProvider);
  return db.watchDeadlinesByProject(projectId);
});

/// Overdue deadlines (before today).
final overdueDeadlinesProvider = StreamProvider<List<Deadline>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchOverdueDeadlines();
});

/// Today's deadlines.
final todayDeadlinesProvider = StreamProvider<List<Deadline>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchTodayDeadlines();
});

/// Upcoming deadlines (after today).
final upcomingDeadlinesProvider = StreamProvider<List<Deadline>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchUpcomingDeadlines();
});
