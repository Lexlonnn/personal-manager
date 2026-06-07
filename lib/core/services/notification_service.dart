import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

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
    const initSettings = InitializationSettings(android: androidSettings);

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

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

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
  }) async {
    await cancelDeadlineNotifications(deadlineId);

    final now = DateTime.now();

    // 2-day reminder
    final twoDaysBefore = dueDate.subtract(const Duration(days: 2));
    if (twoDaysBefore.isAfter(now)) {
      await _scheduleNotification(
        id: deadlineId * 10 + 1,
        title: projectName,
        body: '$deadlineTitle — Due ${_formatDate(dueDate)}',
        scheduledDate: twoDaysBefore,
      );
    }

    // 1-day reminder
    final oneDayBefore = dueDate.subtract(const Duration(days: 1));
    if (oneDayBefore.isAfter(now)) {
      await _scheduleNotification(
        id: deadlineId * 10 + 2,
        title: projectName,
        body: '$deadlineTitle — Due ${_formatDate(dueDate)}',
        scheduledDate: oneDayBefore,
      );
    }
  }

  /// Cancel all notifications for a given deadline.
  Future<void> cancelDeadlineNotifications(int deadlineId) async {
    await _plugin.cancel(id: deadlineId * 10 + 1);
    await _plugin.cancel(id: deadlineId * 10 + 2);
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'lexlonnn_deadlines',
      'Deadline Reminders',
      channelDescription: 'Notifications for upcoming deadlines',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzScheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
