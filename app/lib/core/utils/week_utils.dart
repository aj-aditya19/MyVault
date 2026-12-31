class WeekUtils {
  WeekUtils._();

  // TEMPORARY TEST DATE
  static const bool testMode = false;
  static final DateTime testDate = DateTime(2027, 1, 1);

  // Returns actual date or test date.
  static DateTime get now => testMode ? testDate : DateTime.now();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static DateTime startOfWeek(DateTime date) {
    final dayOfYear = DateTime(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime(date.year, 1, 1)).inDays;

    return DateTime(date.year, 1, 1 + (dayOfYear ~/ 7) * 7);
  }

  static DateTime endOfWeek(DateTime date) {
    final start = startOfWeek(date);
    return DateTime(start.year, start.month, start.day + 6);
  }

  static int weekYear(DateTime date) => date.year;

  static int weekNumber(DateTime date) {
    final dayOfYear = DateTime(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime(date.year, 1, 1)).inDays;

    return (dayOfYear ~/ 7) + 1;
  }

  static int daysElapsed(DateTime date) {
    final dayOfYear = DateTime(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime(date.year, 1, 1)).inDays;

    return (dayOfYear % 7) + 1;
  }

  static int daysLeft(DateTime date) => 8 - daysElapsed(date);

  static String taskKey(DateTime date) =>
      'Week-${weekNumber(date)} (${weekYear(date)})';

  static bool isSameMoneyWeek(Map week, DateTime date) =>
      week['week_number'] == weekNumber(date) &&
      (week['week_year'] ?? 2026) == weekYear(date);

  static DateTime startOfWeekNumber(int year, int number) =>
      DateTime(year, 1, 1 + (number - 1) * 7);

  static String rangeLabel(int year, int number) {
    final start = startOfWeekNumber(year, number);
    final end = DateTime(start.year, start.month, start.day + 6);

    return '${start.day} ${_months[start.month - 1]} - '
        '${end.day} ${_months[end.month - 1]}';
  }
}
