import 'package:app/core/services/storage_service.dart';
import 'package:app/core/utils/date_range.dart';
import 'package:app/core/utils/week_utils.dart';
import 'package:app/core/widgets/range_selector.dart';
import 'package:flutter/material.dart';

enum SummarySection { study, task, money }

class SectionSummary extends StatefulWidget {
  const SectionSummary({super.key, required this.section});

  final SummarySection section;

  @override
  State<SectionSummary> createState() => _SectionSummaryState();
}

class _SectionSummaryState extends State<SectionSummary> {
  Map<String, String> _stats = {};

  @override
  void initState() {
    super.initState();
    AppRange.selected.addListener(load);
    StorageService.revision.addListener(load);
    load();
  }

  @override
  void dispose() {
    AppRange.selected.removeListener(load);
    StorageService.revision.removeListener(load);
    super.dispose();
  }

  Future<void> load() async {
    final range = AppRange.selected.value;
    final stats = switch (widget.section) {
      SummarySection.study => await study(range),
      SummarySection.task => await tasks(range),
      SummarySection.money => await money(range),
    };
    if (mounted && range == AppRange.selected.value) {
      setState(() => _stats = stats);
    }
  }

  double _average(num total, int count) => count == 0 ? 0 : total / count;

  Future<Map<String, String>> study(AppRange range) async {
    var minutes = 0;
    var sessions = 0;
    final days = <String>{};
    for (final s in await StorageService.readList('study_sessions')) {
      final date = DateTime.tryParse('${s['date']}');
      if (date == null || !range.contains(date)) continue;
      minutes += (s['durationMinutes'] as num? ?? 0).toInt();
      sessions++;
      days.add('${date.year}-${date.month}-${date.day}');
    }
    final hours = minutes / 60;
    return {
      'Hours studied': hours.toStringAsFixed(1),
      'Avg hours per study day': _average(
        hours,
        days.length,
      ).toStringAsFixed(1),
      'Sessions': '$sessions',
    };
  }

  Future<Map<String, String>> tasks(AppRange range) async {
    var total = 0;
    var done = 0;
    var dailyDone = 0;
    var days = 0;

    final daily = await StorageService.readMap('tasks');
    daily.forEach((key, value) {
      if (value is! List || value.isEmpty || !range.containsKey(key)) return;
      final count = value.where((t) => t['isDone'] == true).length;
      total += value.length;
      done += count;
      dailyDone += count;
      days++;
    });

    final weekly = await StorageService.readMap('weeklytasks');
    weekly.forEach((key, value) {
      if (value is! List || !range.containsWeekKey(key)) return;
      total += value.length;
      done += value.where((t) => t['isDone'] == true).length;
    });

    return {
      'Tasks completed': '$done / $total',
      'Completion': '${(_average(done, total) * 100).round()}%',
      'Avg daily tasks done': _average(dailyDone, days).toStringAsFixed(1),
    };
  }

  Future<Map<String, String>> money(AppRange range) async {
    num spent = 0;
    final days = <String>{};
    final weeks = <String>{};
    for (final week in await StorageService.readList('weeklymoney')) {
      for (final item in range.spendingOf(week)) {
        spent += item['amount'] as num? ?? 0;
        final date =
            DateTime.tryParse('${item['spent_at']}') ??
            WeekUtils.startOfWeekNumber(
              week['week_year'] ?? 2026,
              week['week_number'] ?? 1,
            );
        days.add('${date.year}-${date.month}-${date.day}');
        weeks.add('${week['week_year'] ?? 2026}-${week['week_number']}');
      }
    }
    var earned = 0.0;
    for (final item in await StorageService.readList('earnings')) {
      final date = DateTime.tryParse('${item['date']}');
      if (date != null && range.contains(date)) {
        earned += (item['amount'] as num? ?? 0).toDouble();
      }
    }

    return {
      'Total earned': '₹${earned.toStringAsFixed(0)}',
      'Total spent': '₹${spent.toStringAsFixed(0)}',
      'Avg per spending day':
          '₹${_average(spent, days.length).toStringAsFixed(0)}',
      'Avg per week': '₹${_average(spent, weeks.length).toStringAsFixed(0)}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const Align(alignment: Alignment.centerRight, child: RangeSelector()),
        Row(
          children: [
            for (final stat in _stats.entries)
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        FittedBox(
                          child: Text(
                            stat.value,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          stat.key,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
