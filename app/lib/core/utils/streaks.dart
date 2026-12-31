// Streak calculations for tasks, study and earnings.

// This function turns a date into a day number, so next days differ by 1.
int dayIndex(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

// This function turns a date into a month number, so next months differ by 1.
int monthIndex(DateTime d) => d.year * 12 + d.month;

// This function returns the date as "YYYY-MM-DD" text.
String isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

// This class holds the current and best streak.
class Streak {
  const Streak(this.current, this.best);

  final int current;
  final int best;

  // This function counts streaks. An unfinished today (or this month) does
  // not break the current streak.
  factory Streak.of(Iterable<DateTime> dates, {bool monthly = false}) {
    final index = monthly ? monthIndex : dayIndex;
    final now = index(DateTime.now());
    final done = dates.map(index).where((i) => i <= now).toSet();

    var current = 0;
    var i = done.contains(now) ? now : now - 1;
    while (done.contains(i)) {
      current++;
      i--;
    }

    var best = 0;
    var run = 0;
    int? previous;
    for (final value in done.toList()..sort()) {
      run = previous != null && value == previous + 1 ? run + 1 : 1;
      if (run > best) best = run;
      previous = value;
    }
    return Streak(current, best);
  }
}
