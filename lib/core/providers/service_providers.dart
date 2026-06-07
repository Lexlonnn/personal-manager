import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import 'database_provider.dart';

/// Notification service (singleton).
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});

/// Authentication service (singleton).
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService.instance;
});

/// Backup service (needs database).
final backupServiceProvider = Provider<BackupService>((ref) {
  final db = ref.watch(databaseProvider);
  return BackupService(db);
});
