import 'package:app/core/utils/week_utils.dart';
import 'package:app/Screens/Task/weeklyhistory.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/core/services/daily_reminder_service.dart';
import 'package:app/core/services/storage_service.dart';

class WeeklyTask extends StatefulWidget {
  const WeeklyTask({super.key});

  @override
  State<WeeklyTask> createState() => _WeeklyTaskState();
}

class _WeeklyTaskState extends State<WeeklyTask> {
  final TextEditingController controller = TextEditingController();

  Map<String, List<Map<String, dynamic>>> allWeeklyTasks = {};

  static const String box_name = 'weekly_tasks';

  // Uses the centralized test date.
  String get currentWeekKey => WeekUtils.taskKey(WeekUtils.now);

  List<Map<String, dynamic>> get currentWeekTasks {
    return allWeeklyTasks[currentWeekKey] ?? [];
  }

  Future<void> initFile() async {
    Map<String, dynamic> decoded = await StorageService.readMap(box_name);

    if (decoded.isEmpty) {
      final dir = await getApplicationDocumentsDirectory();
      final legacy = await StorageService.readLegacyPath(
        '${dir.path}/MyVault/weekly_tasks.txt',
      );

      if (legacy is Map && legacy.isNotEmpty) {
        decoded = Map<String, dynamic>.from(legacy);
        await StorageService.write(box_name, decoded);
      }
    }

    if (!mounted) return;

    setState(() {
      allWeeklyTasks = decoded.map<String, List<Map<String, dynamic>>>(
        (key, value) => MapEntry(
          key,
          (value as List)
              .map<Map<String, dynamic>>(
                (item) => {"title": item["title"], "isDone": item["isDone"]},
              )
              .toList(),
        ),
      );
    });
  }

  Future<void> saveTasks() async {
    await StorageService.write(box_name, allWeeklyTasks);
    await DailyReminderService.schedule();
  }

  @override
  void initState() {
    super.initState();
    initFile();
  }

  void addTask() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      allWeeklyTasks.putIfAbsent(currentWeekKey, () => []);
      allWeeklyTasks[currentWeekKey]!.add({"title": text, "isDone": false});
      controller.clear();
    });

    await saveTasks();
  }

  void toggleTask(int index) async {
    setState(() {
      allWeeklyTasks[currentWeekKey]![index]["isDone"] =
          !allWeeklyTasks[currentWeekKey]![index]["isDone"];
    });

    await saveTasks();
  }

  void deleteTask(int index) async {
    setState(() {
      allWeeklyTasks[currentWeekKey]!.removeAt(index);
    });

    await saveTasks();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // IMPORTANT: Uses test date instead of actual system date.
    final now = WeekUtils.now;

    final weekNumber = WeekUtils.weekNumber(now);
    final startOfWeek = WeekUtils.startOfWeek(now);
    final endOfWeek = WeekUtils.endOfWeek(now);

    String formatDate(DateTime date) {
      return "${date.day}/${date.month}";
    }

    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: "Week: ",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: "$weekNumber",
                      style: const TextStyle(fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
                style: const TextStyle(fontSize: 18),
              ),

              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: "Dates: ",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text:
                          "${formatDate(startOfWeek)} - ${formatDate(endOfWeek)}",
                      style: const TextStyle(fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
                style: const TextStyle(fontSize: 18),
              ),
            ],
          ),

          const Divider(height: 20, thickness: 2),
          const SizedBox(height: 10),

          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const Weeklyhistory(),
                    ),
                  );
                },
                icon: const Icon(Icons.history_rounded),
                label: const Text("History"),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.30),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: "Enter weekly task",
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: addTask,
                  icon: const Icon(Icons.add_circle, color: Colors.blue),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          const Divider(height: 20, thickness: 2),
          const SizedBox(height: 10),

          Expanded(
            child: ListView.builder(
              itemCount: currentWeekTasks.length,
              itemBuilder: (context, index) {
                final task = currentWeekTasks[index];

                return ListTile(
                  leading: Icon(
                    task["isDone"]
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: task["isDone"] ? Colors.green : Colors.grey,
                  ),
                  title: Text(
                    task["title"],
                    style: TextStyle(
                      decoration: task["isDone"]
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  onTap: () => toggleTask(index),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => deleteTask(index),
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
