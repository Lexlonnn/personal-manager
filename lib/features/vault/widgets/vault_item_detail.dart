import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../providers/vault_providers.dart';
import 'vault_item_form.dart';

void showVaultItemDetail(BuildContext context, WidgetRef ref, DecryptedVaultItem item) {
  showAppBottomSheet(
    context,
    builder: (context) => VaultItemDetail(item: item),
  );
}

class VaultItemDetail extends ConsumerStatefulWidget {
  final DecryptedVaultItem item;

  const VaultItemDetail({super.key, required this.item});

  @override
  ConsumerState<VaultItemDetail> createState() => _VaultItemDetailState();
}

class _VaultItemDetailState extends ConsumerState<VaultItemDetail> {
  bool _showData1 = false;
  bool _showData2 = false;

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label copied to clipboard')),
      );
    }
  }

  Future<void> _delete() async {
    final db = ref.read(databaseProvider);
    await db.deleteVaultItemById(widget.item.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isPassword = widget.item.type == 'password';

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BottomSheetHandle(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.item.title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_rounded, color: AppColors.mutedText),
                    onPressed: () {
                      Navigator.pop(context);
                      showVaultItemForm(context, ref, widget.item);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                    onPressed: _delete,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          if (widget.item.data1 != null && widget.item.data1!.isNotEmpty)
            _buildSecureField(
              label: isPassword ? 'Username / Email' : 'ID Number',
              value: widget.item.data1!,
              isVisible: _showData1,
              onToggleVisibility: () => setState(() => _showData1 = !_showData1),
            ),
            
          if (isPassword && widget.item.data2 != null && widget.item.data2!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSecureField(
              label: 'Password',
              value: widget.item.data2!,
              isVisible: _showData2,
              onToggleVisibility: () => setState(() => _showData2 = !_showData2),
            ),
          ],

          if (widget.item.notes != null && widget.item.notes!.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Notes', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(widget.item.notes!),
            ),
          ],
          
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSecureField({
    required String label,
    required String value,
    required bool isVisible,
    required VoidCallback onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  isVisible ? value : '••••••••',
                  style: const TextStyle(fontSize: 16, letterSpacing: 1.1),
                ),
              ),
              IconButton(
                icon: Icon(
                  isVisible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: AppColors.mutedText,
                ),
                onPressed: onToggleVisibility,
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, color: AppColors.primaryAccent),
                onPressed: () => _copyToClipboard(value, label),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
