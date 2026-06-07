import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Priority levels for projects.
enum Priority {
  high,
  medium,
  low;

  String get label {
    switch (this) {
      case Priority.high:
        return 'High';
      case Priority.medium:
        return 'Medium';
      case Priority.low:
        return 'Low';
    }
  }

  Color get color {
    switch (this) {
      case Priority.high:
        return AppColors.high;
      case Priority.medium:
        return AppColors.medium;
      case Priority.low:
        return AppColors.low;
    }
  }

  IconData get icon {
    switch (this) {
      case Priority.high:
        return Icons.keyboard_double_arrow_up_rounded;
      case Priority.medium:
        return Icons.remove_rounded;
      case Priority.low:
        return Icons.keyboard_double_arrow_down_rounded;
    }
  }

  static Priority fromString(String value) {
    switch (value.toLowerCase()) {
      case 'high':
        return Priority.high;
      case 'low':
        return Priority.low;
      default:
        return Priority.medium;
    }
  }
}
