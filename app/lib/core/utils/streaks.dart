// Turn a date into a day number, so next days differ by 1.
int dayIndex(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

//Turn a date into a month number, so next months differ by 1.
int monthIndex(DateTime d) => d.year * 12 + d.month;

// Convert date = "YYYY-MM-DD"
String isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

class Streak {
  const Streak(this.current, this.best);

  final int current;
  final int best;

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
      if (run > best) {
        best = run;
      }
      previous = value;
    }
    return Streak(current, best);
  }
}
