import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';

/// Handles JSON backup export and import.
class BackupService {
  final AppDatabase _db;

  BackupService(this._db);

  static const _backupVersion = 1;

  // ── Export ──────────────────────────────────────────────────────

  /// Export all data as a JSON file. Returns the file path or null if cancelled.
  Future<String?> exportBackup() async {
    final data = await _gatherData();
    final jsonString = const JsonEncoder.withIndent('  ').convert(data);

    // Get a temporary file path first
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final fileName = 'lexlonnn_backup_$timestamp.json';
    final tempFile = File('${dir.path}/$fileName');
    await tempFile.writeAsString(jsonString);

    // Let user pick save location
    final result = await FilePicker.saveFile(
      dialogTitle: 'Save Lexlonnn Backup',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: utf8.encode(jsonString),
    );

    // Clean up temp file
    if (await tempFile.exists()) {
      await tempFile.delete();
    }

    return result;
  }

  Future<Map<String, dynamic>> _gatherData() async {
    final workspaces = await _db.getAllWorkspaces();
    final projects = await _db.getAllProjects();
    final tasks = await _db.getAllTasks();
    final deadlines = await _db.getAllDeadlines();
    final notes = await _db.getAllNotes();
    final inboxItems = await _db.getAllInboxItems();
    final vaultItems = await _db.getAllVaultItems();
    final prefs = await SharedPreferences.getInstance();

    return {
      'version': _backupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'workspaces': workspaces.map(_workspaceToMap).toList(),
      'projects': projects.map(_projectToMap).toList(),
      'tasks': tasks.map(_taskToMap).toList(),
      'deadlines': deadlines.map(_deadlineToMap).toList(),
      'notes': notes.map(_noteToMap).toList(),
      'inboxItems': inboxItems.map(_inboxItemToMap).toList(),
      'vaultItems': vaultItems.map(_vaultItemToMap).toList(),
      'settings': {
        'pinHash': prefs.getString('lexlonnn_pin_hash'),
        'fingerprintEnabled': prefs.getBool('lexlonnn_fingerprint_enabled'),
        'userName': prefs.getString('lexlonnn_user_name'),
        'onboardingComplete': prefs.getBool('lexlonnn_onboarding_complete'),
      },
    };
  }

  // ── Import ─────────────────────────────────────────────────────

  /// Import data from a JSON backup file. Returns true if successful.
  Future<bool> importBackup() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Select Lexlonnn Backup',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result == null || result.files.isEmpty) return false;

    final filePath = result.files.single.path;
    if (filePath == null) return false;

    try {
      final file = File(filePath);
      final jsonString = await file.readAsString();
      final data = json.decode(jsonString) as Map<String, dynamic>;

      if (data['version'] == null) {
        throw const FormatException('Invalid backup file: missing version');
      }

      await _restoreData(data);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _restoreData(Map<String, dynamic> data) async {
    // Clear existing data
    await _db.clearAllData();

    await _db.batch((batch) {
      // Restore workspaces
      final workspaces = data['workspaces'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.workspaces, workspaces.map((w) => _mapToWorkspaceCompanion(w as Map<String, dynamic>)));

      // Restore projects
      final projects = data['projects'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.projects, projects.map((p) => _mapToProjectCompanion(p as Map<String, dynamic>)));

      // Restore tasks
      final tasks = data['tasks'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.tasks, tasks.map((t) => _mapToTaskCompanion(t as Map<String, dynamic>)));

      // Restore deadlines
      final deadlines = data['deadlines'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.deadlines, deadlines.map((d) => _mapToDeadlineCompanion(d as Map<String, dynamic>)));

      // Restore notes
      final notes = data['notes'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.notes, notes.map((n) => _mapToNoteCompanion(n as Map<String, dynamic>)));

      // Restore inbox items
      final inboxItems = data['inboxItems'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.inboxItems, inboxItems.map((i) => _mapToInboxItemCompanion(i as Map<String, dynamic>)));

      // Restore vault items
      final vaultItems = data['vaultItems'] as List<dynamic>? ?? [];
      batch.insertAll(
          _db.vaultItems, vaultItems.map((v) => _mapToVaultItemCompanion(v as Map<String, dynamic>)));
    });

    // Restore settings
    final settings = data['settings'] as Map<String, dynamic>?;
    if (settings != null) {
      final prefs = await SharedPreferences.getInstance();
      if (settings['pinHash'] != null) {
        await prefs.setString('lexlonnn_pin_hash', settings['pinHash'] as String);
      }
      if (settings['fingerprintEnabled'] != null) {
        await prefs.setBool(
            'lexlonnn_fingerprint_enabled', settings['fingerprintEnabled'] as bool);
      }
      if (settings['userName'] != null) {
        await prefs.setString('lexlonnn_user_name', settings['userName'] as String);
      }
      if (settings['onboardingComplete'] != null) {
        await prefs.setBool('lexlonnn_onboarding_complete', settings['onboardingComplete'] as bool);
      }
    }
  }

  // ── Serialization Helpers ──────────────────────────────────────

  Map<String, dynamic> _workspaceToMap(Workspace w) => {
        'id': w.id,
        'type': w.type,
        'isSecure': w.isSecure,
        'name': w.name,
        'title': w.title,
        'startDate': w.startDate?.toIso8601String(),
        'endDate': w.endDate?.toIso8601String(),
        'notes': w.notes,
        'createdAt': w.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _projectToMap(Project p) => {
        'id': p.id,
        'workspaceId': p.workspaceId,
        'name': p.name,
        'description': p.description,
        'startDate': p.startDate?.toIso8601String(),
        'endDate': p.endDate?.toIso8601String(),
        'priority': p.priority,
        'status': p.status,
        'notes': p.notes,
        'createdAt': p.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _taskToMap(Task t) => {
        'id': t.id,
        'projectId': t.projectId,
        'title': t.title,
        'description': t.description,
        'status': t.status,
        'createdAt': t.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _deadlineToMap(Deadline d) => {
        'id': d.id,
        'projectId': d.projectId,
        'title': d.title,
        'description': d.description,
        'deadlineDate': d.deadlineDate.toIso8601String(),
        'hasTime': d.hasTime,
        'isCompleted': d.isCompleted,
        'createdAt': d.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _noteToMap(Note n) => {
        'id': n.id,
        'projectId': n.projectId,
        'content': n.content,
        'createdAt': n.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _inboxItemToMap(InboxItem i) => {
        'id': i.id,
        'content': i.content,
        'createdAt': i.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _vaultItemToMap(VaultItem v) => {
        'id': v.id,
        'type': v.type,
        'title': v.title,
        'encryptedData1': v.encryptedData1,
        'encryptedData2': v.encryptedData2,
        'encryptedNotes': v.encryptedNotes,
        'createdAt': v.createdAt.toIso8601String(),
      };

  // ── Deserialization Helpers ────────────────────────────────────

  WorkspacesCompanion _mapToWorkspaceCompanion(Map<String, dynamic> m) =>
      WorkspacesCompanion(
        id: Value(m['id'] as int),
        type: Value(m['type'] as String),
        isSecure: Value(m['isSecure'] as bool),
        name: Value(m['name'] as String),
        title: Value(m['title'] as String? ?? ''),
        startDate: Value(m['startDate'] != null
            ? DateTime.parse(m['startDate'] as String)
            : null),
        endDate: Value(m['endDate'] != null
            ? DateTime.parse(m['endDate'] as String)
            : null),
        notes: Value(m['notes'] as String? ?? ''),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );

  ProjectsCompanion _mapToProjectCompanion(Map<String, dynamic> m) =>
      ProjectsCompanion(
        id: Value(m['id'] as int),
        workspaceId: Value(m['workspaceId'] as int),
        name: Value(m['name'] as String),
        description: Value(m['description'] as String? ?? ''),
        startDate: Value(m['startDate'] != null
            ? DateTime.parse(m['startDate'] as String)
            : null),
        endDate: Value(m['endDate'] != null
            ? DateTime.parse(m['endDate'] as String)
            : null),
        priority: Value(m['priority'] as String? ?? 'medium'),
        status: Value(m['status'] as String? ?? 'active'),
        notes: Value(m['notes'] as String? ?? ''),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );

  TasksCompanion _mapToTaskCompanion(Map<String, dynamic> m) =>
      TasksCompanion(
        id: Value(m['id'] as int),
        projectId: Value(m['projectId'] as int),
        title: Value(m['title'] as String),
        description: Value(m['description'] as String? ?? ''),
        status: Value(m['status'] as String? ?? 'pending'),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );

  DeadlinesCompanion _mapToDeadlineCompanion(Map<String, dynamic> m) =>
      DeadlinesCompanion(
        id: Value(m['id'] as int),
        projectId: Value(m['projectId'] as int),
        title: Value(m['title'] as String),
        description: Value(m['description'] as String? ?? ''),
        deadlineDate: Value(DateTime.parse(m['deadlineDate'] as String)),
        hasTime: Value(m['hasTime'] as bool? ?? false),
        isCompleted: Value(m['isCompleted'] as bool? ?? false),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );

  NotesCompanion _mapToNoteCompanion(Map<String, dynamic> m) =>
      NotesCompanion(
        id: Value(m['id'] as int),
        projectId: Value(m['projectId'] as int),
        content: Value(m['content'] as String),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );

  InboxItemsCompanion _mapToInboxItemCompanion(Map<String, dynamic> m) =>
      InboxItemsCompanion(
        id: Value(m['id'] as int),
        content: Value(m['content'] as String),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );

  VaultItemsCompanion _mapToVaultItemCompanion(Map<String, dynamic> m) =>
      VaultItemsCompanion(
        id: Value(m['id'] as int),
        type: Value(m['type'] as String),
        title: Value(m['title'] as String),
        encryptedData1: Value(m['encryptedData1'] as String?),
        encryptedData2: Value(m['encryptedData2'] as String?),
        encryptedNotes: Value(m['encryptedNotes'] as String?),
        createdAt: Value(DateTime.parse(m['createdAt'] as String)),
      );
}
