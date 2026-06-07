import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';

/// Card displaying a workspace in the list.
class WorkspaceCard extends StatelessWidget {
  final Workspace workspace;
  final int projectCount;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const WorkspaceCard({
    super.key,
    required this.workspace,
    this.projectCount = 0,
    this.onTap,
    this.onLongPress,
  });

  IconData get _typeIcon {
    switch (workspace.type) {
      case 'company':
        return Icons.business_rounded;
      case 'client':
        return Icons.person_rounded;
      case 'self_project':
        return Icons.rocket_launch_rounded;
      default:
        return Icons.folder_rounded;
    }
  }

  String get _typeLabel {
    switch (workspace.type) {
      case 'company':
        return 'Company';
      case 'client':
        return 'Client';
      case 'self_project':
        return 'Self Project';
      default:
        return 'Workspace';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _typeIcon,
                    color: AppColors.primaryAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workspace.name,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_typeLabel • $projectCount projects',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.mutedText,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
