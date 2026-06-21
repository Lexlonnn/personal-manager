import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/widgets/auth_gate.dart';

/// Settings screen with Security, Backup, and About sections.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userNameAsync = ref.watch(userProvider);
    final userName = userNameAsync.value ?? 'Lexlonnn';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(
            'Settings',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            children: [
              // ── Security ─────────────────────────────────────
              _SectionHeader(title: 'Security'),
              _SettingsTile(
                icon: Icons.pin_rounded,
                title: 'Change PIN',
                subtitle: 'Update your secure area PIN',
                onTap: () => _changePin(context, ref),
              ),
              _FingerprintTile(),
              const SizedBox(height: 8),

              // ── Notifications ──────────────────────────────────
              const _SectionHeader(title: 'Notifications'),
              const _NotificationSettingsTile(),
              const SizedBox(height: 8),

              // ── Backup ───────────────────────────────────────
              _SectionHeader(title: 'Backup'),
              _SettingsTile(
                icon: Icons.upload_rounded,
                title: 'Export Backup',
                subtitle: 'Save all data as JSON file',
                onTap: () => _exportBackup(context, ref),
              ),
              _SettingsTile(
                icon: Icons.download_rounded,
                title: 'Import Backup',
                subtitle: 'Restore data from JSON file',
                onTap: () => _importBackup(context, ref),
              ),
              const SizedBox(height: 8),

              // ── About ────────────────────────────────────────
              _SectionHeader(title: 'About'),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.terminal_rounded,
                        color: AppColors.primaryAccent,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      userName,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Your Personal Command Center',
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Version 1.0.0',
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _changePin(BuildContext context, WidgetRef ref) async {
    // First verify current PIN (if set)
    final authService = ref.read(authServiceProvider);
    final hasPin = await authService.isPinSet();

    if (hasPin) {
      if (!context.mounted) return;
      final verified = await showPinVerifyDialog(context, ref);
      if (!verified) return;
    }

    // Then set new PIN
    if (!context.mounted) return;
    final set = await showPinVerifyDialog(context, ref);
    if (set) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN updated successfully')),
      );
    }
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final auth = ref.read(authServiceProvider);
    final fingerprintEnabled = await auth.isFingerprintEnabled();
    final biometricAvail = await auth.isBiometricAvailable();
    
    if (fingerprintEnabled && biometricAvail) {
      final authenticated = await auth.authenticateWithBiometric();
      if (!context.mounted) return;
      if (!authenticated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authentication required to export backup')),
        );
        return;
      }
    }

    if (!context.mounted) return;

    final backupService = ref.read(backupServiceProvider);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await backupService.exportBackup();
      if (!context.mounted) return;
      Navigator.pop(context); // dismiss loading

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup exported successfully')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Backup'),
        content: const Text(
          'This will replace all existing data with the backup data. Are you sure?',
          style: TextStyle(color: AppColors.secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:
                const Text('Cancel', style: TextStyle(color: AppColors.mutedText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import',
                style: TextStyle(color: AppColors.primaryAccent)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final backupService = ref.read(backupServiceProvider);

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final success = await backupService.importBackup();
      if (!context.mounted) return;
      Navigator.pop(context); // dismiss loading

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? 'Backup imported successfully' : 'Import cancelled',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.mutedText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primaryAccent, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: AppColors.mutedText, size: 20),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      ),
    );
  }
}

class _FingerprintTile extends ConsumerStatefulWidget {
  @override
  ConsumerState<_FingerprintTile> createState() => _FingerprintTileState();
}

class _FingerprintTileState extends ConsumerState<_FingerprintTile> {
  bool _enabled = true;
  bool _available = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final auth = ref.read(authServiceProvider);
    final enabled = await auth.isFingerprintEnabled();
    final available = await auth.isBiometricAvailable();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _available = available;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: SwitchListTile(
        secondary: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.fingerprint_rounded,
              color: AppColors.primaryAccent, size: 20),
        ),
        title: const Text(
          'Fingerprint',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          _available
              ? (_enabled ? 'Enabled' : 'Disabled')
              : 'Not available on this device',
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
        ),
        value: _enabled && _available,
        onChanged: _available
            ? (value) async {
                final auth = ref.read(authServiceProvider);
                
                final authenticated = await auth.authenticateWithBiometric();
                if (!context.mounted) return;
                if (!authenticated) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Authentication required to ${value ? "enable" : "disable"} fingerprint')),
                  );
                  return;
                }
                
                await auth.setFingerprintEnabled(value);
                if (mounted) {
                  setState(() => _enabled = value);
                }
              }
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      ),
    );
  }
}

class _NotificationSettingsTile extends StatefulWidget {
  const _NotificationSettingsTile();

  @override
  State<_NotificationSettingsTile> createState() => _NotificationSettingsTileState();
}

class _NotificationSettingsTileState extends State<_NotificationSettingsTile> {
  int _earlyDays = 1;
  int _finalMins = 60;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _earlyDays = prefs.getInt('notif_early_reminder_days') ?? 1;
        _finalMins = prefs.getInt('notif_final_reminder_mins') ?? 60;
      });
    }
  }

  Future<void> _setEarly(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notif_early_reminder_days', days);
    if (mounted) setState(() => _earlyDays = days);
  }

  Future<void> _setFinal(int mins) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notif_final_reminder_mins', mins);
    if (mounted) setState(() => _finalMins = mins);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SettingsDropdownTile<int>(
          icon: Icons.calendar_today_rounded,
          title: 'Early Reminder',
          subtitle: 'Before the deadline',
          value: _earlyDays,
          items: const [
            DropdownMenuItem(value: 1, child: Text('1 Day Before')),
            DropdownMenuItem(value: 2, child: Text('2 Days Before')),
            DropdownMenuItem(value: 7, child: Text('1 Week Before')),
            DropdownMenuItem(value: -1, child: Text('None')),
          ],
          onChanged: (v) => _setEarly(v ?? 1),
        ),
        _SettingsDropdownTile<int>(
          icon: Icons.timer_rounded,
          title: 'Final Reminder',
          subtitle: 'Unswipeable persistent alert',
          value: _finalMins,
          items: const [
            DropdownMenuItem(value: 15, child: Text('15 Mins Before')),
            DropdownMenuItem(value: 60, child: Text('1 Hour Before')),
            DropdownMenuItem(value: 180, child: Text('3 Hours Before')),
            DropdownMenuItem(value: -1, child: Text('None')),
          ],
          onChanged: (v) => _setFinal(v ?? 60),
        ),
      ],
    );
  }
}

class _SettingsDropdownTile<T> extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _SettingsDropdownTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primaryAccent, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
        ),
        trailing: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            items: items,
            onChanged: onChanged,
            icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.mutedText),
            dropdownColor: AppColors.cardSurface,
            style: const TextStyle(
              color: AppColors.primaryAccent,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
