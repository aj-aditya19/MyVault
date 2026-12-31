// History of weekly tasks.
import 'package:app/core/utils/week_utils.dart';
import 'package:app/core/widgets/range_selector.dart';
import 'package:app/core/utils/date_range.dart';
import 'package:flutter/material.dart';
import 'package:app/core/services/storage_service.dart';

// This widget shows past weeks of tasks.
class Weeklyhistory extends StatefulWidget {
  const Weeklyhistory({super.key});

  // This function creates the state of this widget.
  @override
  State<Weeklyhistory> createState() => _WeeklyhistoryState();
}

// This class manages the weekly history.
class _WeeklyhistoryState extends State<Weeklyhistory> {
  Map<String, List<Map<String, dynamic>>> weeklyTasks = {};

  // This function redraws the screen when the range changes.
  void _onRange() => setState(() {});

  // This function stops listening when the screen closes.
  @override
  void dispose() {
    AppRange.selected.removeListener(_onRange);
    super.dispose();
  }

  // This function loads history when the screen opens.
  @override
  void initState() {
    super.initState();
    AppRange.selected.addListener(_onRange);
    loadHistory();
  }

  // This function reads saved weekly tasks.
  Future<void> loadHistory() async {
    try {
      final decoded = await StorageService.readMap('weekly_tasks');

      setState(() {
        weeklyTasks = decoded.map(
          (key, value) => MapEntry(
            key,
            (value as List)
                .map<Map<String, dynamic>>(
                  (e) => {"title": e["title"], "isDone": e["isDone"]},
                )
                .toList(),
          ),
        );
      });
    } catch (e) {
      print("Error: $e");
    }
  }

  // This function gives a number to sort weeks by year and week.
  int _weekOrder(String key) {
    final match = RegExp(r'Week-(\d+) \((\d+)\)').firstMatch(key);
    if (match == null) return 0;
    return int.parse(match.group(2)!) * 100 + int.parse(match.group(1)!);
  }

  // This function checks if all tasks of a week were done.
  bool isWeekPassed(List<Map<String, dynamic>> tasks) {
    return tasks.every((task) => task["isDone"] == true);
  }

  // This function turns a week key into a date range.
  String formatWeeklyDate(String input) {
    try {
      final regex = RegExp(r'Week-(\d+) \((\d+)\)');
      final match = regex.firstMatch(input);

      if (match == null) return input;

      final weekNumber = int.parse(match.group(1)!);
      final year = int.parse(match.group(2)!);

      // Weeks from 2027 run Friday to Thursday. Older records keep the
      // Thursday-based dates they were saved with.
      final startDate = WeekUtils.startOfWeekNumber(year, weekNumber);
      final endDate = DateTime(
        startDate.year,
        startDate.month,
        startDate.day + 6,
      );

      const months = [
        "Jan",
        "Feb",
        "Mar",
        "Apr",
        "May",
        "Jun",
        "Jul",
        "Aug",
        "Sep",
        "Oct",
        "Nov",
        "Dec",
      ];

      String start = "${startDate.day} ${months[startDate.month - 1]}";
      String end = "${endDate.day} ${months[endDate.month - 1]}";

      return "Week $weekNumber, $start - $end";
    } catch (e) {
      return input;
    }
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = weeklyTasks.entries
        .where((e) => AppRange.selected.value.containsWeekKey(e.key))
        .toList()
      ..sort((a, b) => _weekOrder(b.key).compareTo(_weekOrder(a.key)));
    int total_weeks = entries.length;
    int total_weeks_pass = entries
        .where((e) => isWeekPassed(e.value))
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Weekly Tasks History"),
        actions: const [RangeSelector()],
        backgroundColor: Colors.transparent,
      ),
      body: entries.isEmpty
          ? const Center(child: Text("No history available"))
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.65,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      Text("Total Weeks: $total_weeks"),
                      Text("Passed: $total_weeks_pass"),
                      Text(
                        "Pass Rate: ${total_weeks > 0 ? ((total_weeks_pass / total_weeks) * 100).toStringAsFixed(2) : "0.00"}%",
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final week = entry.key;
                      final tasks = entry.value;
                      final pass = isWeekPassed(tasks);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.26,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  formatWeeklyDate(week),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  pass ? "PASS" : "FAIL",
                                  style: TextStyle(
                                    color: pass ? Colors.green : scheme.error,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            ...tasks.map((task) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(task["title"])),
                                    Text(
                                      task["isDone"] ? "Done" : "Pending",
                                      style: TextStyle(
                                        color: task["isDone"]
                                            ? Colors.green
                                            : scheme.error,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
