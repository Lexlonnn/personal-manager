import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Manages local notification scheduling for deadline reminders.
class NotificationService {
  NotificationService._();

  static final NotificationService _instance = NotificationService._();
  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Initialize the notification plugin. Call once at app startup.
  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const linuxSettings = LinuxInitializationSettings(defaultActionName: 'Open notification');
    const initSettings = InitializationSettings(
      android: androidSettings,
      linux: linuxSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channel
    const channel = AndroidNotificationChannel(
      'lexlonnn_deadlines',
      'Deadline Reminders',
      description: 'Notifications for upcoming deadlines',
      importance: Importance.high,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    await androidPlugin?.createNotificationChannel(channel);
    
    // Request permissions for Android 13+
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    _initialized = true;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Could navigate to the deadline — for now just a no-op.
  }

  /// Schedule deadline notifications: 2 days before and 1 day before.
  ///
  /// Uses [deadlineId] as the base for unique notification IDs:
  /// - `deadlineId * 10 + 1` = 2-day reminder
  /// - `deadlineId * 10 + 2` = 1-day reminder
  Future<void> scheduleDeadlineNotifications({
    required int deadlineId,
    required String projectName,
    required String deadlineTitle,
    required DateTime dueDate,
    required bool hasTime,
  }) async {
    await cancelDeadlineNotifications(deadlineId);

    final prefs = await SharedPreferences.getInstance();
    final earlyReminderDays = prefs.getInt('notif_early_reminder_days') ?? 1;
    final finalReminderMins = prefs.getInt('notif_final_reminder_mins') ?? 60;

    final now = DateTime.now();

    // Early reminder
    if (earlyReminderDays > 0) {
      DateTime earlyDate;
      if (hasTime) {
        earlyDate = dueDate.subtract(Duration(days: earlyReminderDays));
      } else {
        earlyDate = DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0)
            .subtract(Duration(days: earlyReminderDays));
      }

      if (earlyDate.isAfter(now)) {
        await _scheduleNotification(
          id: deadlineId * 10 + 2,
          title: projectName,
          body: '$deadlineTitle — Due ${_formatDate(dueDate)}',
          scheduledDate: earlyDate,
        );
      }
    }

    // Final reminder (only if time is specified)
    if (hasTime && finalReminderMins > 0) {
      final finalDate = dueDate.subtract(Duration(minutes: finalReminderMins));
      if (finalDate.isAfter(now)) {
        final bodyText = finalReminderMins >= 60
            ? 'Due in ${finalReminderMins ~/ 60} hour(s)'
            : 'Due in $finalReminderMins minutes';
            
        await _scheduleNotification(
          id: deadlineId * 10 + 1,
          title: projectName,
          body: '$deadlineTitle — $bodyText',
          scheduledDate: finalDate,
          isPersistent: true,
        );
      }
    }
  }

  /// Snooze a deadline to only notify 5 minutes before.
  Future<void> snoozeDeadline({
    required int deadlineId,
    required String projectName,
    required String deadlineTitle,
    required DateTime dueDate,
  }) async {
    // Cancel the existing 1-day and 1-hour reminders
    await cancelDeadlineNotifications(deadlineId);

    final now = DateTime.now();
    final fiveMinsBefore = dueDate.subtract(const Duration(minutes: 5));

    // Schedule the 5-min reminder
    if (fiveMinsBefore.isAfter(now)) {
      await _scheduleNotification(
        id: deadlineId * 10 + 3, // ID 3 for snooze
        title: projectName,
        body: '$deadlineTitle — Due in 5 minutes!',
        scheduledDate: fiveMinsBefore,
        isPersistent: true, // Keep it persistent to ensure they see it
      );
    }
  }

  /// Cancel all notifications for a given deadline.
  Future<void> cancelDeadlineNotifications(int deadlineId) async {
    await _plugin.cancel(id: deadlineId * 10 + 1);
    await _plugin.cancel(id: deadlineId * 10 + 2);
    await _plugin.cancel(id: deadlineId * 10 + 3);
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    bool isPersistent = false,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      'lexlonnn_deadlines',
      'Deadline Reminders',
      channelDescription: 'Notifications for upcoming deadlines',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      ongoing: isPersistent,
      autoCancel: !isPersistent,
    );

    const linuxDetails = LinuxNotificationDetails();

    final details = NotificationDetails(
      android: androidDetails,
      linux: linuxDetails,
    );

    final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzScheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      // flutter_local_notifications does not support zonedSchedule on Linux.
      // We catch the error so it doesn't crash the app or interrupt the flow.
      print('Failed to schedule notification: $e');
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
