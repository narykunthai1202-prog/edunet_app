import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// One sub-task item inside a TodoItem.
class SubTask {
  final String id;
  String title;
  bool done;
  String icon;

  SubTask({
    required this.id,
    required this.title,
    this.done = false,
    this.icon = '📝',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'done': done,
      'icon': icon,
    };
  }

  factory SubTask.fromMap(Map<String, dynamic> map) {
    return SubTask(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      done: map['done'] as bool? ?? false,
      icon: map['icon'] as String? ?? '📝',
    );
  }

  SubTask copyWith({
    String? title,
    bool? done,
    String? icon,
  }) {
    return SubTask(
      id: id,
      title: title ?? this.title,
      done: done ?? this.done,
      icon: icon ?? this.icon,
    );
  }
}

/// One task, shown as a colored bar in the month grid and as a full
/// row on the day detail page.
class TodoItem {
  final String id;
  final String title;
  final DateTime date; // normalized to y/m/d, no time component
  final String? time; // optional display label, e.g. "5:30am"
  final Color color;
  final bool done;
  final bool hasReminder; // whether a local notification should fire at `time`

  // New extended features matching the task creation mockup
  final String? timeOfDay; // e.g. "Morning", "Afternoon", "Evening", "Night"
  final String? duration; // e.g. "15m", "30m", "1h", "1h 15m"
  final String? repeat; // e.g. "Daily", "Weekly", "Monthly", "None"
  final String? icon; // emoji or icon string e.g. "☀️", "💧", "🏃", "🍳"
  final List<SubTask> subTasks;

  TodoItem({
    required this.id,
    required this.title,
    required this.date,
    required this.color,
    this.time,
    this.done = false,
    this.hasReminder = false,
    this.timeOfDay,
    this.duration,
    this.repeat,
    this.icon,
    this.subTasks = const [],
  });

  /// A stable integer id derived from the string uuid, needed because
  /// flutter_local_notifications requires an int id per scheduled
  /// notification (so we can cancel/reschedule the exact same one).
  int get notificationId => id.hashCode & 0x7FFFFFFF;

  /// True only when there's actually something to schedule: a reminder
  /// was requested AND a time was given.
  bool get shouldScheduleReminder => hasReminder && time != null;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'time': time,
      'color': color.toARGB32(),
      'done': done,
      'hasReminder': hasReminder,
      'timeOfDay': timeOfDay,
      'duration': duration,
      'repeat': repeat,
      'icon': icon,
      'subTasks': subTasks.map((s) => s.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory TodoItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final ts = (data['date'] as Timestamp).toDate();

    final rawSubTasks = data['subTasks'] as List<dynamic>? ?? [];
    final subTasks = rawSubTasks
        .whereType<Map<String, dynamic>>()
        .map(SubTask.fromMap)
        .toList();

    return TodoItem(
      id: doc.id,
      title: data['title'] as String? ?? '',
      date: DateTime(ts.year, ts.month, ts.day),
      time: data['time'] as String?,
      color: Color(
        data['color'] as int? ?? AppColors.todoPalette.first.toARGB32(),
      ),
      done: data['done'] as bool? ?? false,
      hasReminder: data['hasReminder'] as bool? ?? false,
      timeOfDay: data['timeOfDay'] as String?,
      duration: data['duration'] as String?,
      repeat: data['repeat'] as String?,
      icon: data['icon'] as String?,
      subTasks: subTasks,
    );
  }

  TodoItem copyWith({
    String? title,
    DateTime? date,
    String? time,
    Color? color,
    bool? done,
    bool? hasReminder,
    String? timeOfDay,
    String? duration,
    String? repeat,
    String? icon,
    List<SubTask>? subTasks,
  }) {
    return TodoItem(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      color: color ?? this.color,
      done: done ?? this.done,
      hasReminder: hasReminder ?? this.hasReminder,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      duration: duration ?? this.duration,
      repeat: repeat ?? this.repeat,
      icon: icon ?? this.icon,
      subTasks: subTasks ?? this.subTasks,
    );
  }
}
