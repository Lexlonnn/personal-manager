import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Horizontal progress bar showing completion percentage.
class CompletionBar extends StatelessWidget {
  /// Value between 0.0 and 1.0.
  final double percentage;
  final double height;
  final bool showLabel;

  const CompletionBar({
    super.key,
    required this.percentage,
    this.height = 6,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (percentage * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '$percent%',
              style: TextStyle(
                color: _barColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: LinearProgressIndicator(
              value: percentage.clamp(0.0, 1.0),
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(_barColor),
            ),
          ),
        ),
      ],
    );
  }

  Color get _barColor {
    if (percentage >= 1.0) return AppColors.success;
    if (percentage >= 0.5) return AppColors.primaryAccent;
    if (percentage >= 0.25) return AppColors.medium;
    return AppColors.mutedText;
  }
}
