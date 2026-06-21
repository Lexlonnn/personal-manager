import 'package:intl/intl.dart';

/// Date formatting and comparison helpers.
class AppDateUtils {
  AppDateUtils._();

  static final _monthDayFormat = DateFormat('MMM d');
  static final _fullFormat = DateFormat('MMM d, yyyy');
  static final _timeFormat = DateFormat('h:mm a');

  /// Format a date relative to today.
  ///
  /// Returns "Today", "Tomorrow", "Yesterday", or "MMM d" / "MMM d, yyyy".
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';

    if (date.year == now.year) {
      return _monthDayFormat.format(date);
    }
    return _fullFormat.format(date);
  }

  /// Format as "MMM d, yyyy".
  static String formatFull(DateTime date) => _fullFormat.format(date);

  /// Format as "MMM d".
  static String formatShort(DateTime date) => _monthDayFormat.format(date);

  /// Format time as "h:mm a".
  static String formatTime(DateTime date) => _timeFormat.format(date);

  /// Check if a date is before today (overdue).
  static bool isOverdue(DateTime date, {bool hasTime = false}) {
    final now = DateTime.now();
    if (hasTime) {
      return date.isBefore(now);
    } else {
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(date.year, date.month, date.day);
      return target.isBefore(today);
    }
  }

  /// Check if a date is today.
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// Check if a date is after today.
  static bool isUpcoming(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.isAfter(today);
  }

  /// Returns how many days until a date. Negative if overdue.
  static int daysUntil(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.difference(today).inDays;
  }

  /// Human-readable days remaining text.
  static String daysRemainingText(DateTime date) {
    final days = daysUntil(date);
    if (days < 0) return '${-days}d overdue';
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return '$days days left';
  }
}
