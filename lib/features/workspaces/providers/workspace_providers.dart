import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';

/// All workspaces stream.
final allWorkspacesProvider = StreamProvider<List<Workspace>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllWorkspaces();
});

/// Secure workspaces only.
final secureWorkspacesProvider = StreamProvider<List<Workspace>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchSecureWorkspaces();
});

/// Normal (non-secure) workspaces only.
final normalWorkspacesProvider = StreamProvider<List<Workspace>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchNormalWorkspaces();
});

/// Single workspace by ID.
final workspaceDetailProvider =
    FutureProvider.family<Workspace, int>((ref, id) {
  final db = ref.watch(databaseProvider);
  return db.getWorkspaceById(id);
});
