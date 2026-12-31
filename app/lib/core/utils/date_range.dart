// Date range used to filter tasks, study and money data.
import 'package:app/core/utils/week_utils.dart';
import 'package:flutter/material.dart';

// This lists the ranges you can choose.
enum RangeType {
  thisYear('This year'),
  today('Today'),
  yesterday('Yesterday'),
  last7Days('Last 7 days'),
  last30Days('Last 30 days'),
  thisWeek('This week'),
  lastWeek('Last week'),
  thisMonth('This month'),
  lastMonth('Last month'),
  lastYear('Last year'),
  allTime('All time'),
  custom('Custom dates');

  const RangeType(this.label);
  final String label;
}

// This class holds the selected range. Both end days are included.
class AppRange {
  const AppRange(this.type, [this.custom]);

  final RangeType type;
  final DateTimeRange? custom;

  // The range shared by all screens. The app opens with this year.
  static final ValueNotifier<AppRange> selected = ValueNotifier(
    const AppRange(RangeType.thisYear),
  );

  // This function returns the first and last day of the range.
  DateTimeRange get days {
    final now = DateTime.now();
    final y = now.year, m = now.month, d = now.day;
    final today = DateTime(y, m, d);
    final week = WeekUtils.startOfWeek(today);
    DateTimeRange range(DateTime a, DateTime b) =>
        DateTimeRange(start: a, end: b);

    switch (type) {
      case RangeType.thisYear:
        return range(DateTime(y, 1, 1), DateTime(y, 12, 31));
      case RangeType.today:
        return range(today, today);
      case RangeType.yesterday:
        final day = DateTime(y, m, d - 1);
        return range(day, day);
      case RangeType.last7Days:
        return range(DateTime(y, m, d - 6), today);
      case RangeType.last30Days:
        return range(DateTime(y, m, d - 29), today);
      case RangeType.thisWeek:
        return range(week, WeekUtils.endOfWeek(today));
      case RangeType.lastWeek:
        return range(
          DateTime(week.year, week.month, week.day - 7),
          DateTime(week.year, week.month, week.day - 1),
        );
      case RangeType.thisMonth:
        return range(DateTime(y, m, 1), DateTime(y, m + 1, 0));
      case RangeType.lastMonth:
        return range(DateTime(y, m - 1, 1), DateTime(y, m, 0));
      case RangeType.lastYear:
        return range(DateTime(y - 1, 1, 1), DateTime(y - 1, 12, 31));
      case RangeType.allTime:
        return range(DateTime(2000), DateTime(2100));
      case RangeType.custom:
        return custom ?? range(today, today);
    }
  }

  // This function returns the text shown for the range.
  String get label {
    if (type != RangeType.custom || custom == null) return type.label;
    String f(DateTime x) => '${x.day}/${x.month}/${x.year}';
    return '${f(custom!.start)} - ${f(custom!.end)}';
  }

  // This function checks if a date is inside the range.
  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(days.start) && !day.isAfter(days.end);
  }

  // This function checks if a saved task day such as "2027-1-1" is inside.
  bool containsKey(String key) {
    final p = key.split('-').map(int.tryParse).toList();
    if (p.length != 3 || p.contains(null)) return false;
    return contains(DateTime(p[0]!, p[1]!, p[2]!));
  }

  // This function checks if any day of a saved week is inside the range.
  bool overlapsWeek(int year, int number) {
    final start = WeekUtils.startOfWeekNumber(year, number);
    final end = DateTime(start.year, start.month, start.day + 6);
    return !end.isBefore(days.start) && !start.isAfter(days.end);
  }

  // This function checks a weekly task key such as "Week-1 (2027)".
  bool containsWeekKey(String key) {
    final match = RegExp(r'Week-(\d+) \((\d+)\)').firstMatch(key);
    if (match == null) return false;
    return overlapsWeek(
      int.parse(match.group(2)!),
      int.parse(match.group(1)!),
    );
  }

  // This function returns the expenses of a saved week that are in the range.
  List spendingOf(Map week) {
    final start = WeekUtils.startOfWeekNumber(
      week['week_year'] ?? 2026,
      week['week_number'] ?? 1,
    );
    return (week['spending'] as List? ?? []).where((item) {
      final date = DateTime.tryParse('${item['spent_at']}') ?? start;
      return contains(date);
    }).toList();
  }
}
