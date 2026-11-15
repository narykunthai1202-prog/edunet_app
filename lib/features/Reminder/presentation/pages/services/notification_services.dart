import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';
import '../models/todo_item.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (e) {
      debugPrint('Could not get local timezone: $e');
      tz.setLocalLocation(tz.getLocation('UTC')); // Fallback
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
    );

    // សុំសិទ្ធិ Android 13+ ពេលចាប់ផ្ដើមកម្មវិធី
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      // សុំសិទ្ធិ Exact Alarm សម្រាប់ Android 14+
      await androidPlugin.requestExactAlarmsPermission();
    }

    _initialized = true;
  }

  static Future<void> scheduleForTodo(TodoItem todo) async {
    await cancelForTodo(todo);
    if (!todo.shouldScheduleReminder) return;

    final scheduledDate = _resolveScheduledDate(todo);
    if (scheduledDate == null) {
      debugPrint('Notification skipped: Could not parse time for ${todo.title}');
      return;
    }

    if (scheduledDate.isBefore(DateTime.now())) {
      debugPrint('Notification skipped: Scheduled time is in the past (${todo.title})');
      return;
    }

    try {
      await _plugin.zonedSchedule(
        id: todo.notificationId,
        title: todo.title,
        body: todo.time != null ? 'Scheduled for ${todo.time}' : 'Task reminder',
        scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'todo_reminders_channel',
            'Task reminders',
            channelDescription: 'Reminders for your tasks',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      debugPrint('Successfully scheduled notification for: ${todo.title} at $scheduledDate');
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }

  static Future<void> cancelForTodo(TodoItem todo) {
    return _plugin.cancel(id: todo.notificationId);
  }

  // 👉 បន្ថែម Method នេះចូលទីនេះដើម្បីដោះស្រាយ Error ក្រហម
  static Future<void> cancelById(String todoId) {
    return _plugin.cancel(id: todoId.hashCode & 0x7FFFFFFF);
  }
  static DateTime? _resolveScheduledDate(TodoItem todo) {
    final raw = todo.time?.trim().toLowerCase();
    if (raw == null || raw.isEmpty) return null;

    final match = RegExp(r'^(\d{1,2})(?::(\d{2}))?\s*(am|pm)?$')
        .firstMatch(raw);
    if (match == null) return null;

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2) ?? '0');
    final meridiem = match.group(3);

    if (meridiem == 'pm' && hour != 12) hour += 12;
    if (meridiem == 'am' && hour == 12) hour = 0;
    if (hour > 23 || minute > 59) return null;

    return DateTime(    
      todo.date.year,
      todo.date.month,
      todo.date.day,
      hour,
      minute,
    );
  }
}