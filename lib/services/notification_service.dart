import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/goal.dart';
import '../models/user_settings.dart';

class NotificationService {
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static Future<NotificationService> init() async {
    tzdata.initializeTimeZones();
    final localName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localName));

    final plugin = FlutterLocalNotificationsPlugin();
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await plugin.initialize(const InitializationSettings(iOS: iosInit));
    return NotificationService(plugin);
  }

  Future<bool> requestPermission() async {
    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    return await iosImpl?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }

  /// Schedule (or reschedule) the daily reminder for one goal.
  Future<void> scheduleGoalReminder({
    required Goal goal,
    required UserSettings settings,
  }) async {
    final override = goal.reminderOverride;
    final enabled = override?.enabled ?? settings.defaultReminderEnabled;
    if (!enabled) {
      await cancelGoalReminder(goal.id);
      return;
    }
    final minutes = override?.minutesOfDay ?? settings.defaultReminderMinutesOfDay;
    final message = override?.message ?? settings.defaultReminderMessage;

    final notifId = _notifIdForGoal(goal.id);
    await _plugin.cancel(notifId);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      notifId,
      goal.name,
      message,
      scheduled,
      const NotificationDetails(
        iOS: DarwinNotificationDetails(presentSound: true),
      ),
      matchDateTimeComponents: DateTimeComponents.time,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelGoalReminder(String goalId) =>
      _plugin.cancel(_notifIdForGoal(goalId));

  Future<void> rescheduleAll({
    required List<Goal> goals,
    required UserSettings settings,
  }) async {
    for (final g in goals) {
      await scheduleGoalReminder(goal: g, settings: settings);
    }
  }

  int _notifIdForGoal(String goalId) =>
      goalId.hashCode & 0x7fffffff; // positive int
}
