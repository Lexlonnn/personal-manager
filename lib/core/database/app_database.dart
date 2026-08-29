import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ═══════════════════════════════════════════════════════════════════
//  TABLE DEFINITIONS
// ═══════════════════════════════════════════════════════════════════

/// Workspaces table — stores companies, clients, self-projects, and custom workspaces.
class Workspaces extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // company, client, self_project, custom
  BoolColumn get isSecure => boolean().withDefault(const Constant(false))();
  TextColumn get name => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Projects table — each project belongs to a workspace.
class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workspaceId => integer().references(Workspaces, #id)();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get priority => text().withDefault(const Constant('medium'))(); // high, medium, low
  TextColumn get status => text().withDefault(const Constant('active'))(); // active, completed
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Tasks table — each task belongs to a project.
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(Projects, #id)();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('pending'))(); // pending, completed
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Deadlines table — each deadline belongs to a project.
class Deadlines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(Projects, #id)();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get deadlineDate => dateTime()();
  BoolColumn get hasTime => boolean().withDefault(const Constant(false))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Notes table — each note belongs to a project.
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(Projects, #id)();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// InboxItems table — quick capture items.
class InboxItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// VaultItems table — secure storage.
class VaultItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // 'password' or 'identity'
  TextColumn get title => text()(); // "Netflix", "PAN Card"
  TextColumn get encryptedData1 => text().nullable()(); // Username / ID Number
  TextColumn get encryptedData2 => text().nullable()(); // Password / ""
  TextColumn get encryptedNotes => text().nullable()(); // Additional details
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// ProjectDocuments table — files attached to a project.
class ProjectDocuments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(Projects, #id)();
  TextColumn get name => text()();
  TextColumn get filePath => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ═══════════════════════════════════════════════════════════════════
//  DATABASE CLASS
// ═══════════════════════════════════════════════════════════════════

@DriftDatabase(tables: [
  Workspaces,
  Projects,
  Tasks,
  Deadlines,
  Notes,
  InboxItems,
  VaultItems,
  ProjectDocuments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(deadlines, deadlines.hasTime);
        }
        if (from < 3) {
          await m.addColumn(deadlines, deadlines.isCompleted);
        }
        if (from < 4) {
          await m.createTable(vaultItems);
        }
        if (from < 5) {
          await m.createTable(projectDocuments);
        }
      },
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'lexlonnn_db');
  }

  // ── Workspace Queries ───────────────────────────────────────────

  Future<List<Workspace>> getAllWorkspaces() => select(workspaces).get();

  Stream<List<Workspace>> watchAllWorkspaces() => select(workspaces).watch();

  Stream<List<Workspace>> watchSecureWorkspaces() =>
      (select(workspaces)..where((w) => w.isSecure.equals(true))).watch();

  Stream<List<Workspace>> watchNormalWorkspaces() =>
      (select(workspaces)..where((w) => w.isSecure.equals(false))).watch();

  Future<Workspace> getWorkspaceById(int id) =>
      (select(workspaces)..where((w) => w.id.equals(id))).getSingle();

  Future<int> insertWorkspace(WorkspacesCompanion entry) =>
      into(workspaces).insert(entry);

  Future<bool> updateWorkspace(WorkspacesCompanion entry) =>
      update(workspaces).replace(Workspace(
        id: entry.id.value,
        type: entry.type.value,
        isSecure: entry.isSecure.value,
        name: entry.name.value,
        title: entry.title.value,
        startDate: entry.startDate.value,
        endDate: entry.endDate.value,
        notes: entry.notes.value,
        createdAt: entry.createdAt.value,
      ));

  Future<int> deleteWorkspaceById(int id) =>
      (delete(workspaces)..where((w) => w.id.equals(id))).go();

  // ── Project Queries ─────────────────────────────────────────────

  Stream<List<Project>> watchProjectsByWorkspace(int workspaceId) =>
      (select(projects)..where((p) => p.workspaceId.equals(workspaceId))).watch();

  Stream<List<Project>> watchActiveProjectsByWorkspace(int workspaceId) =>
      (select(projects)
            ..where((p) =>
                p.workspaceId.equals(workspaceId) & p.status.equals('active')))
          .watch();

  Stream<List<Project>> watchCompletedProjectsByWorkspace(int workspaceId) =>
      (select(projects)
            ..where((p) =>
                p.workspaceId.equals(workspaceId) &
                p.status.equals('completed')))
          .watch();

  Future<Project> getProjectById(int id) =>
      (select(projects)..where((p) => p.id.equals(id))).getSingle();

  Future<int> insertProject(ProjectsCompanion entry) =>
      into(projects).insert(entry);

  Future<void> updateProjectFields(int id, ProjectsCompanion entry) =>
      (update(projects)..where((p) => p.id.equals(id))).write(entry);

  Future<int> deleteProjectById(int id) =>
      (delete(projects)..where((p) => p.id.equals(id))).go();

  Future<void> markProjectCompleted(int id) =>
      (update(projects)..where((p) => p.id.equals(id)))
          .write(const ProjectsCompanion(status: Value('completed')));

  Future<void> markProjectActive(int id) =>
      (update(projects)..where((p) => p.id.equals(id)))
          .write(const ProjectsCompanion(status: Value('active')));

  // ── Task Queries ────────────────────────────────────────────────

  Stream<List<Task>> watchTasksByProject(int projectId) =>
      (select(tasks)..where((t) => t.projectId.equals(projectId))).watch();

  Future<List<Task>> getTasksByProject(int projectId) =>
      (select(tasks)..where((t) => t.projectId.equals(projectId))).get();

  Future<int> insertTask(TasksCompanion entry) =>
      into(tasks).insert(entry);

  Future<void> updateTaskFields(int id, TasksCompanion entry) =>
      (update(tasks)..where((t) => t.id.equals(id))).write(entry);

  Future<int> deleteTaskById(int id) =>
      (delete(tasks)..where((t) => t.id.equals(id))).go();

  Future<void> toggleTaskStatus(int id, String newStatus) =>
      (update(tasks)..where((t) => t.id.equals(id)))
          .write(TasksCompanion(status: Value(newStatus)));

  /// Returns completion percentage for a project (0.0 to 1.0).
  Future<double> getCompletionPercentage(int projectId) async {
    final allTasks = await getTasksByProject(projectId);
    if (allTasks.isEmpty) return 0.0;
    final completed = allTasks.where((t) => t.status == 'completed').length;
    return completed / allTasks.length;
  }

  Stream<List<Task>> watchOverdueTasks() {
    // Tasks that are pending and belong to projects with end dates that have passed
    return (select(tasks)..where((t) => t.status.equals('pending'))).watch();
  }

  // ── Deadline Queries ────────────────────────────────────────────

  Stream<List<Deadline>> watchDeadlinesByProject(int projectId) =>
      (select(deadlines)
            ..where((d) => d.projectId.equals(projectId) & d.isCompleted.equals(false)))
          .watch();

  Future<List<Deadline>> getDeadlinesByProject(int projectId) =>
      (select(deadlines)
            ..where((d) => d.projectId.equals(projectId) & d.isCompleted.equals(false)))
          .get();

  Future<int> insertDeadline(DeadlinesCompanion entry) =>
      into(deadlines).insert(entry);

  Future<void> updateDeadlineFields(int id, DeadlinesCompanion entry) =>
      (update(deadlines)..where((d) => d.id.equals(id))).write(entry);

  Future<int> deleteDeadlineById(int id) =>
      (delete(deadlines)..where((d) => d.id.equals(id))).go();

  Future<void> markDeadlineCompleted(int id) =>
      (update(deadlines)..where((d) => d.id.equals(id)))
          .write(const DeadlinesCompanion(isCompleted: Value(true)));

  /// Overdue deadlines: deadlineDate < start of today
  Stream<List<Deadline>> watchOverdueDeadlines() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return (select(deadlines)
          ..where((d) => d.deadlineDate.isSmallerThanValue(startOfDay) & d.isCompleted.equals(false))
          ..orderBy([(d) => OrderingTerm.asc(d.deadlineDate)]))
        .watch();
  }

  /// Today's deadlines: deadlineDate is today
  Stream<List<Deadline>> watchTodayDeadlines() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return (select(deadlines)
          ..where((d) =>
              d.deadlineDate.isBiggerOrEqualValue(startOfDay) &
              d.deadlineDate.isSmallerOrEqualValue(endOfDay) &
              d.isCompleted.equals(false))
          ..orderBy([(d) => OrderingTerm.asc(d.deadlineDate)]))
        .watch();
  }

  /// Upcoming deadlines: deadlineDate > end of today
  Stream<List<Deadline>> watchUpcomingDeadlines() {
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return (select(deadlines)
          ..where((d) => d.deadlineDate.isBiggerThanValue(endOfDay) & d.isCompleted.equals(false))
          ..orderBy([(d) => OrderingTerm.asc(d.deadlineDate)]))
        .watch();
  }

  Future<List<Deadline>> getAllDeadlines() => select(deadlines).get();

  // ── Note Queries ────────────────────────────────────────────────

  Stream<List<Note>> watchNotesByProject(int projectId) =>
      (select(notes)..where((n) => n.projectId.equals(projectId))).watch();

  Future<int> insertNote(NotesCompanion entry) =>
      into(notes).insert(entry);

  Future<void> updateNoteFields(int id, NotesCompanion entry) =>
      (update(notes)..where((n) => n.id.equals(id))).write(entry);

  Future<int> deleteNoteById(int id) =>
      (delete(notes)..where((n) => n.id.equals(id))).go();

  // ── Project Document Queries ──────────────────────────────────────

  Stream<List<ProjectDocument>> watchDocumentsByProject(int projectId) =>
      (select(projectDocuments)..where((d) => d.projectId.equals(projectId))).watch();

  Future<int> insertProjectDocument(ProjectDocumentsCompanion entry) =>
      into(projectDocuments).insert(entry);

  Future<void> updateProjectDocument(int id, String newName, String newPath) =>
      (update(projectDocuments)..where((d) => d.id.equals(id)))
          .write(ProjectDocumentsCompanion(name: Value(newName), filePath: Value(newPath)));

  Future<int> deleteProjectDocumentById(int id) =>
      (delete(projectDocuments)..where((d) => d.id.equals(id))).go();

  // ── Inbox Queries ───────────────────────────────────────────────

  Stream<List<InboxItem>> watchAllInboxItems() =>
      (select(inboxItems)..orderBy([(i) => OrderingTerm.desc(i.createdAt)]))
          .watch();

  Future<List<InboxItem>> getAllInboxItems() => select(inboxItems).get();

  Future<int> insertInboxItem(InboxItemsCompanion entry) =>
      into(inboxItems).insert(entry);

  Future<int> deleteInboxItemById(int id) =>
      (delete(inboxItems)..where((i) => i.id.equals(id))).go();

  // ── Vault Queries ───────────────────────────────────────────────

  Stream<List<VaultItem>> watchAllVaultItems() =>
      (select(vaultItems)..orderBy([(v) => OrderingTerm.desc(v.createdAt)])).watch();

  Future<List<VaultItem>> getAllVaultItems() => select(vaultItems).get();

  Future<int> insertVaultItem(VaultItemsCompanion entry) =>
      into(vaultItems).insert(entry);

  Future<bool> updateVaultItem(VaultItemsCompanion entry) =>
      update(vaultItems).replace(VaultItem(
        id: entry.id.value,
        type: entry.type.value,
        title: entry.title.value,
        encryptedData1: entry.encryptedData1.value,
        encryptedData2: entry.encryptedData2.value,
        encryptedNotes: entry.encryptedNotes.value,
        createdAt: entry.createdAt.value,
      ));

  Future<int> deleteVaultItemById(int id) =>
      (delete(vaultItems)..where((v) => v.id.equals(id))).go();

  // ── Bulk Operations (for backup/restore) ────────────────────────

  Future<void> clearAllData() async {
    await delete(projectDocuments).go();
    await delete(vaultItems).go();
    await delete(inboxItems).go();
    await delete(notes).go();
    await delete(tasks).go();
    await delete(deadlines).go();
    await delete(projects).go();
    await delete(workspaces).go();
  }

  Future<List<Project>> getAllProjects() => select(projects).get();
  Future<List<Task>> getAllTasks() => select(tasks).get();
  Future<List<Note>> getAllNotes() => select(notes).get();
}
