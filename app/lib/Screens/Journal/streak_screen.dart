// Daily and monthly streaks for tasks, study and earnings.
import 'package:app/core/services/storage_service.dart';
import 'package:app/core/utils/streaks.dart';
import 'package:flutter/material.dart';

// This widget shows your streaks.
class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

// This class collects the days that count for each streak.
class _StreakScreenState extends State<StreakScreen> {
  final List<DateTime> _taskDays = [];
  final List<DateTime> _studyDays = [];
  final List<DateTime> _earnDays = [];
  bool _monthly = false;
  bool _loading = true;

  // This function loads the data when the screen opens.
  @override
  void initState() {
    super.initState();
    _load();
  }

  // This function finds the days that count for each streak.
  Future<void> _load() async {
    final tasks = await StorageService.readMap('tasks');
    tasks.forEach((key, value) {
      final p = key.split('-').map(int.tryParse).toList();
      if (p.length != 3 || p.contains(null)) return;
      // A day counts when all of its tasks are done.
      if (value is List &&
          value.isNotEmpty &&
          value.every((t) => t['isDone'] == true)) {
        _taskDays.add(DateTime(p[0]!, p[1]!, p[2]!));
      }
    });

    for (final s in await StorageService.readList('study_sessions')) {
      final date = DateTime.tryParse('${s['date']}');
      if (date != null && (s['durationMinutes'] ?? 0) > 0) {
        _studyDays.add(date);
      }
    }

    for (final e in await StorageService.readList('earnings')) {
      final date = DateTime.tryParse('${e['date']}');
      if (date != null) _earnDays.add(date);
    }

    if (mounted) setState(() => _loading = false);
  }

  // This function builds one streak card.
  Widget _card(String title, IconData icon, List<DateTime> dates) {
    final streak = Streak.of(dates, monthly: _monthly);
    final unit = _monthly ? 'months' : 'days';
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text('Best: ${streak.best} $unit'),
        trailing: Text(
          '🔥 ${streak.current} $unit',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Streaks')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Daily')),
                    ButtonSegment(value: true, label: Text('Monthly')),
                  ],
                  selected: {_monthly},
                  onSelectionChanged: (v) => setState(() => _monthly = v.first),
                ),
                const SizedBox(height: 12),
                _card('Tasks', Icons.task_alt, _taskDays),
                _card('Study', Icons.menu_book, _studyDays),
                _card('Money earned', Icons.savings_outlined, _earnDays),
              ],
            ),
    );
  }
}
