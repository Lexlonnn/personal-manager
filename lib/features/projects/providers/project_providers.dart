import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';

/// All projects in a workspace.
final projectsByWorkspaceProvider =
    StreamProvider.family<List<Project>, int>((ref, workspaceId) {
  final db = ref.watch(databaseProvider);
  return db.watchProjectsByWorkspace(workspaceId);
});

/// Active projects in a workspace.
final activeProjectsProvider =
    StreamProvider.family<List<Project>, int>((ref, workspaceId) {
  final db = ref.watch(databaseProvider);
  return db.watchActiveProjectsByWorkspace(workspaceId);
});

/// Completed projects in a workspace.
final completedProjectsProvider =
    StreamProvider.family<List<Project>, int>((ref, workspaceId) {
  final db = ref.watch(databaseProvider);
  return db.watchCompletedProjectsByWorkspace(workspaceId);
});

/// Single project by ID.
final projectDetailProvider =
    FutureProvider.family<Project, int>((ref, id) {
  final db = ref.watch(databaseProvider);
  return db.getProjectById(id);
});
