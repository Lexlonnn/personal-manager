import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/vault_providers.dart';
import '../widgets/vault_item_detail.dart';
import '../widgets/vault_item_form.dart';

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  @override
  Widget build(BuildContext context) {
    final vaultAsync = ref.watch(vaultItemsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vault'),
      ),
      body: vaultAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.security_rounded, size: 64, color: AppColors.mutedText),
                  const SizedBox(height: 16),
                  const Text('Your Vault is Empty', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  const Text('Tap + to securely store credentials.', style: TextStyle(color: AppColors.mutedText)),
                ],
              ),
            );
          }

          final passwords = items.where((i) => i.type == 'password').toList();
          final identities = items.where((i) => i.type == 'identity').toList();

          return ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: [
              if (passwords.isNotEmpty) ...[
                _sectionHeader('Passwords'),
                ...passwords.map((item) => _buildVaultTile(context, item)),
              ],
              if (identities.isNotEmpty) ...[
                _sectionHeader('Identity Documents'),
                ...identities.map((item) => _buildVaultTile(context, item)),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showVaultItemForm(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.mutedText,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildVaultTile(BuildContext context, DecryptedVaultItem item) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.cardSurface,
        child: Icon(
          item.type == 'password' ? Icons.password_rounded : Icons.badge_rounded,
          color: AppColors.primaryAccent,
          size: 20,
        ),
      ),
      title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: const Text(
        'Tap to view securely',
        style: TextStyle(color: AppColors.mutedText, fontSize: 12),
      ),
      trailing: const Icon(Icons.fingerprint_rounded, color: AppColors.mutedText, size: 20),
      onTap: () async {
        final success = await AuthService.instance.authenticate();
        if (success && mounted) {
          showVaultItemDetail(context, ref, item);
        }
      },
    );
  }
}
