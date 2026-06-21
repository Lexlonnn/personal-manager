import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/date_utils.dart';

/// Small chip showing formatted date. Red if overdue.
class DateChip extends StatelessWidget {
  final DateTime date;
  final bool showRelative;
  final bool hasTime;

  const DateChip({
    super.key,
    required this.date,
    this.showRelative = true,
    this.hasTime = false,
  });

  @override
  Widget build(BuildContext context) {
    final isOverdue = AppDateUtils.isOverdue(date, hasTime: hasTime);
    final isToday = AppDateUtils.isToday(date);
    final text = showRelative
        ? AppDateUtils.formatRelative(date)
        : AppDateUtils.formatFull(date);

    final bgColor = isOverdue
        ? AppColors.error.withValues(alpha: 0.15)
        : isToday
            ? AppColors.primaryAccent.withValues(alpha: 0.15)
            : AppColors.cardSurface;

    final textColor = isOverdue
        ? AppColors.error
        : isToday
            ? AppColors.primaryAccent
            : AppColors.secondaryText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.schedule_rounded,
            size: 14,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
