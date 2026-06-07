import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../authentication/widgets/auth_gate.dart';

import '../providers/workspace_providers.dart';
import '../widgets/workspace_card.dart';
import '../widgets/workspace_form.dart';
import 'workspace_detail_screen.dart';
import 'secure_workspaces_screen.dart';

/// Workspaces screen with Secure Area and Normal Workspaces.
class WorkspacesScreen extends ConsumerWidget {
  const WorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Workspaces',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Organize your work',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedText,
                        ),
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add_rounded,
                      size: 20, color: Colors.white),
                ),
                onSelected: (value) =>
                    _handleAdd(context, ref, value),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'company',
                    child: ListTile(
                      leading:
                          Icon(Icons.business_rounded, color: AppColors.primaryAccent),
                      title: Text('Company'),
                      subtitle: Text('Secure', style: TextStyle(fontSize: 11)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'client',
                    child: ListTile(
                      leading:
                          Icon(Icons.person_rounded, color: AppColors.primaryAccent),
                      title: Text('Client'),
                      subtitle: Text('Secure', style: TextStyle(fontSize: 11)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'self_project',
                    child: ListTile(
                      leading: Icon(Icons.rocket_launch_rounded,
                          color: AppColors.primaryAccent),
                      title: Text('Self Project'),
                      subtitle: Text('Secure', style: TextStyle(fontSize: 11)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'custom',
                    child: ListTile(
                      leading:
                          Icon(Icons.folder_rounded, color: AppColors.secondaryText),
                      title: Text('Workspace'),
                      subtitle: Text('Normal', style: TextStyle(fontSize: 11)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _unlockAndGo(context, ref),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primaryAccent.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.fingerprint_rounded,
                        size: 24, color: AppColors.primaryAccent),
                    const SizedBox(width: 12),
                    Text(
                      'Secure Workspaces',
                      style: TextStyle(
                        color: AppColors.primaryAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            children: const [
              _NormalWorkspacesSection(),
              SizedBox(height: 80),
            ],
          ),
        ),
      ],
    );
  }

  void _handleAdd(BuildContext context, WidgetRef ref, String type) {
    final isSecure = type != 'custom';
    showAppBottomSheet(
      context,
      builder: (_) => WorkspaceForm(
        isSecure: isSecure,
        workspaceType: type,
      ),
    );
  }
  Future<void> _unlockAndGo(BuildContext context, WidgetRef ref) async {
    final authService = ref.read(authServiceProvider);
    final fingerprintEnabled = await authService.isFingerprintEnabled();
    final biometricAvail = await authService.isBiometricAvailable();

    bool authenticated = false;

    if (fingerprintEnabled && biometricAvail) {
      authenticated = await authService.authenticateWithBiometric();
    }

    if (!authenticated) {
      // Fallback to PIN
      if (!context.mounted) return;
      authenticated = await showPinVerifyDialog(context, ref);
    }

    if (authenticated && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const SecureWorkspacesScreen(),
        ),
      );
    }
  }
}

class _NormalWorkspacesSection extends ConsumerWidget {
  const _NormalWorkspacesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final normalAsync = ref.watch(normalWorkspacesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(Icons.folder_open_rounded,
                  size: 16, color: AppColors.secondaryText),
              const SizedBox(width: 8),
              Text(
                'Workspaces',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        normalAsync.when(
          data: (workspaces) {
            if (workspaces.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'No workspaces yet. Tap + to create one.',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Column(
              children: workspaces.map((w) {
                return FutureBuilder<int>(
                  future: _getProjectCount(ref, w.id),
                  builder: (context, snap) {
                    return WorkspaceCard(
                      workspace: w,
                      projectCount: snap.data ?? 0,
                      onTap: () => _openWorkspace(context, w),
                      onLongPress: () =>
                          _showWorkspaceOptions(context, ref, w),
                    );
                  },
                );
              }).toList(),
            );
          },
          loading: () => const Center(
              child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          )),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ],
    );
  }

  Future<int> _getProjectCount(WidgetRef ref, int workspaceId) async {
    final db = ref.read(databaseProvider);
    final projects = await (db.select(db.projects)
          ..where((p) => p.workspaceId.equals(workspaceId)))
        .get();
    return projects.length;
  }

  void _openWorkspace(BuildContext context, Workspace workspace) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkspaceDetailScreen(workspace: workspace),
      ),
    );
  }

  void _showWorkspaceOptions(
      BuildContext context, WidgetRef ref, Workspace workspace) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondarySurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                showAppBottomSheet(
                  context,
                  builder: (_) => WorkspaceForm(workspace: workspace),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded, color: AppColors.error),
              title:
                  const Text('Delete', style: TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Delete Workspace',
                  message:
                      'Delete "${workspace.name}"? This will also delete all its projects, tasks, deadlines, and notes.',
                );
                if (confirmed) {
                  final db = ref.read(databaseProvider);
                  final projects = await (db.select(db.projects)
                        ..where(
                            (p) => p.workspaceId.equals(workspace.id)))
                      .get();
                  for (final p in projects) {
                    await (db.delete(db.tasks)
                          ..where((t) => t.projectId.equals(p.id)))
                        .go();
                    await (db.delete(db.deadlines)
                          ..where((d) => d.projectId.equals(p.id)))
                        .go();
                    await (db.delete(db.notes)
                          ..where((n) => n.projectId.equals(p.id)))
                        .go();
                  }
                  await (db.delete(db.projects)
                        ..where(
                            (p) => p.workspaceId.equals(workspace.id)))
                      .go();
                  await db.deleteWorkspaceById(workspace.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
