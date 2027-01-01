import 'package:app/core/utils/week_utils.dart';
import 'package:app/core/services/motivation_service.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/core/services/storage_service.dart';

class DailyReminderService {
  DailyReminderService._();
  static const int task_notification_baseID = 910000;
  static const int money_notification_baseID = 920000;
  static const int schedule_notification_baseID = 930000;
  static const List<(int, int)> task_notification_time = [
    (4, 0),
    (8, 0),
    (13, 30),
    (19, 07),
    (21, 07),
  ];
  static const List<(int, int)> money_notification_time = [
    (8, 0),
    (12, 0),
    (16, 0),
    (20, 0),
  ];
  //Set all reminders for today
  static Future<void> schedule() async {
    final notification = NotificationService.instance;
    await notification.init();
    final now = DateTime.now();
    final motivation = await MotivationService.getRandomMessage();
    await sync_tasks(now, motivation);
    await sync_money(now, motivation);
    await sync_schedule(now);
  }

  //Reminds about pending daily and weekly task
  static Future<void> sync_tasks(DateTime now, String motivation) async {
    final tasks = await StorageService.readMap('tasks');
    final todayKey = '${now.year}-${now.month}-${now.day}';
    final rawTodayTasks = tasks[todayKey];
    final todayTasks = rawTodayTasks is List ? rawTodayTasks : <dynamic>[];
    final hasDailyTask = todayTasks.isNotEmpty;
    final hasPendingDailyTask = todayTasks.any(
      (task) => task is Map && task['isDone'] != true,
    );
    final weeklyTasks = await StorageService.readMap('weekly_tasks');
    final weekKey = WeekUtils.taskKey(now);
    final rawWeeklyTasks = weeklyTasks[weekKey];
    final currentWeekTasks = rawWeeklyTasks is List
        ? rawWeeklyTasks
        : <dynamic>[];
    final hasWeeklyTask = currentWeekTasks.isNotEmpty;
    final hasPendingWeeklyTask = currentWeekTasks.any(
      (task) => task is Map && task['isDone'] != true,
    );
    final messages = <String>[];
    if (!hasDailyTask) {
      messages.add("Too lazy to set today's task?");
    } else if (hasPendingDailyTask) {
      messages.add("Too lazy to finish today's task?");
    }

    if (!hasWeeklyTask) {
      messages.add("Want to waste this week? Set a weekly tasks.");
    } else if (hasPendingWeeklyTask) {
      messages.add("Complete the week by completing your weekly tasks.");
    }

    if (messages.isEmpty) {
      await cancel_slot(
        task_notification_baseID,
        task_notification_time.length,
      );
      return;
    }
    final body = '${messages.join(' ')} $motivation';
    await schedule_slot(
      baseId: task_notification_baseID,
      times: task_notification_time,
      title: 'MyVault Notification — Tasks',
      body: body,
    );
  }

  //Reminds about budget
  static Future<void> sync_money(DateTime now, String motivation) async {
    final weeks = await StorageService.readList('weekly_money');
    Map<String, dynamic>? currentWeek;
    for (final week in weeks) {
      if (WeekUtils.isSameMoneyWeek(week, now)) {
        currentWeek = week;
        break;
      }
    }
    final budget = ((currentWeek?['weekly_budget'] as num?) ?? 0).toDouble();
    final hasBudget = budget > 0;
    double spent = 0;
    final spending = (currentWeek?['spending'] as List?) ?? const [];
    for (final item in spending) {
      if (item is Map) {
        spent += ((item['amount'] as num?) ?? 0).toDouble();
      }
    }
    final messages = <String>[];
    if (!hasBudget) {
      messages.add("No budget of the week, are you a billionaire?");
    } else if (spent > budget) {
      messages.add("Don't spend like a billionaire");
    }
    if (messages.isEmpty) {
      await cancel_slot(
        money_notification_baseID,
        money_notification_time.length,
      );
      return;
    }
    final body = '${messages.join(' ')} $motivation';
    await schedule_slot(
      baseId: money_notification_baseID,
      times: money_notification_time,
      title: 'MyVault Notification— Money',
      body: body,
    );
  }

  //Reminds about today's events
  static Future<void> sync_schedule(DateTime now) async {
    final events = await StorageService.readList('schedule_events');
    final todayKey = dateKey(now);
    final todayEvents = events.where((event) {
      return event['date']?.toString() == todayKey && event['isDone'] != true;
    }).toList();
    await cancel_slot(schedule_notification_baseID, 30);
    if (todayEvents.isEmpty) {
      return;
    }
    var notificationIndex = 0;
    for (final event in todayEvents) {
      final start = _parseTime(event['start']?.toString());
      if (start == null) {
        continue;
      }
      final eventTime = DateTime(
        now.year,
        now.month,
        now.day,
        start.hour,
        start.minute,
      );
      final title = event['title']?.toString().trim().isNotEmpty == true
          ? event['title'].toString()
          : 'Your schedule';
      final reminders = <Duration>[
        const Duration(hours: 2),
        const Duration(hours: 1),
        const Duration(minutes: 15),
      ];
      for (final offset in reminders) {
        final reminderTime = eventTime.subtract(offset);
        if (!reminderTime.isAfter(now)) {
          continue;
        }
        if (notificationIndex >= 30) {
          break;
        }
        final id = schedule_notification_baseID + notificationIndex++;
        final offsetText = offset.inMinutes == 15
            ? '15 minutes'
            : '${offset.inHours} hour${offset.inHours == 1 ? '' : 's'}';
        await NotificationService.instance.scheduleAt(
          id: id,
          title: 'MyVault Notification — Schedule',
          body: '$title starts in $offsetText.',
          when: reminderTime,
        );
      }
      if (notificationIndex >= 30) {
        break;
      }
    }
  }

  //Schedule reminder at several times
  static Future<void> schedule_slot({
    required int baseId,
    required List<(int, int)> times,
    required String title,
    required String body,
  }) async {
    await cancel_slot(baseId, times.length);
    final now = DateTime.now();
    for (var i = 0; i < times.length; i++) {
      final (hour, minute) = times[i];
      final when = DateTime(now.year, now.month, now.day, hour, minute);
      if (!when.isAfter(now)) {
        continue;
      }
      await NotificationService.instance.scheduleAt(
        id: baseId + i,
        title: title,
        body: body,
        when: when,
      );
    }
  }

  static Future<void> cancel_slot(int baseId, int count) async {
    for (var i = 0; i < count; i++) {
      await NotificationService.instance.cancel(baseId + i);
    }
  }

  static Future<void> cancelAll() async {
    await cancel_slot(task_notification_baseID, 10);
    await cancel_slot(money_notification_baseID, 10);
    await cancel_slot(schedule_notification_baseID, 30);
  }

  //Return storage key of a date
  static String dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  //Turns "HH:MM" text into a time
  static Time_Value? _parseTime(String? value) {
    if (value == null) {
      return null;
    }
    final parts = value.split(':');
    if (parts.length != 2) {
      return null;
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    return Time_Value(hour, minute);
  }
}

class Time_Value {
  final int hour;
  final int minute;

  const Time_Value(this.hour, this.minute);
}
