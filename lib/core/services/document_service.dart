import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../providers/database_provider.dart';

final documentServiceProvider = Provider<DocumentService>((ref) {
  final db = ref.watch(databaseProvider);
  return DocumentService(db);
});

class DocumentService {
  final AppDatabase _db;
  final _uuid = const Uuid();

  DocumentService(this._db);

  /// Get the directory where project documents are securely stored.
  Future<Directory> _getDocumentsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final docDir = Directory(p.join(appDir.path, 'project_documents'));
    if (!await docDir.exists()) {
      await docDir.create(recursive: true);
    }
    return docDir;
  }

  /// Adds a document to the project as a reference to the original file.
  Future<void> addDocument(File originalFile, int projectId) async {
    final fileName = p.basename(originalFile.path);
    
    // Insert into database as a pointer
    await _db.insertProjectDocument(
      ProjectDocumentsCompanion.insert(
        projectId: projectId,
        name: fileName,
        filePath: originalFile.path,
      ),
    );
  }

  /// Opens the document using the native OS viewer.
  Future<void> openDocument(ProjectDocument document) async {
    final file = File(document.filePath);
    if (await file.exists()) {
      await OpenFilex.open(document.filePath);
    } else {
      throw Exception('File not found at ${document.filePath}');
    }
  }

  /// Exports the document (shares it or saves it to a public location).
  Future<void> exportDocument(ProjectDocument document) async {
    final file = File(document.filePath);
    if (!await file.exists()) {
      throw Exception('File not found to export.');
    }

    // Using share_plus to export the file.
    await Share.shareXFiles(
      [XFile(document.filePath, name: document.name)],
      text: 'Exported document: ${document.name}',
    );
  }

  /// Renames the actual file on the device and updates the database.
  Future<void> renameDocument(ProjectDocument document, String newName) async {
    final file = File(document.filePath);
    
    // Ensure the new name retains the original extension if none was provided
    final ext = p.extension(document.filePath);
    if (ext.isNotEmpty && !newName.toLowerCase().endsWith(ext.toLowerCase())) {
      newName = '$newName$ext';
    }

    if (await file.exists()) {
      final dir = p.dirname(document.filePath);
      final newPath = p.join(dir, newName);
      await file.rename(newPath);
      await _db.updateProjectDocument(document.id, newName, newPath);
    } else {
      // If file doesn't exist, just update the name in the DB as a fallback
      await _db.updateProjectDocument(document.id, newName, document.filePath);
      throw Exception('Physical file not found to rename, but database was updated.');
    }
  }

  /// Removes the document reference from the database.
  /// This does NOT delete the physical file anymore, since it's just a pointer.
  Future<void> deleteDocument(ProjectDocument document) async {
    await _db.deleteProjectDocumentById(document.id);
  }
}
