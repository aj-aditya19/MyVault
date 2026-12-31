// History of weekly budgets and spending.
import 'package:app/core/widgets/range_selector.dart';
import 'package:app/core/utils/date_range.dart';
import 'package:app/core/utils/week_utils.dart';
import 'package:flutter/material.dart';
import 'package:app/core/services/storage_service.dart';

// This widget shows past weeks of spending.
class Moneyhistory extends StatefulWidget {
  const Moneyhistory({super.key});

  // This function creates the state of this widget.
  @override
  State<Moneyhistory> createState() => _MoneyhistoryState();
}

// This class manages the money history.
class _MoneyhistoryState extends State<Moneyhistory> {
  List<Map<String, dynamic>> weeks = [];

  // This function redraws the screen when the range changes.
  void _onRange() => setState(() {});

  // This function stops listening when the screen closes.
  @override
  void dispose() {
    AppRange.selected.removeListener(_onRange);
    super.dispose();
  }

  // This function loads the history when the screen opens.
  @override
  void initState() {
    super.initState();
    AppRange.selected.addListener(_onRange);
    loadHistory();
  }

  // This function reads saved weeks, newest first.
  Future<void> loadHistory() async {
    try {
      final data = await StorageService.readList('weekly_money');
      setState(() {
        weeks = data.reversed.toList();
      });
    } catch (e) {
      print("Error: $e");
    }
  }

  // This function adds up the spending of one week.
  double getTotalSpent(List spending) {
    return spending.fold(0, (sum, item) => sum + (item["amount"] ?? 0));
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final range = AppRange.selected.value;
    final shown = weeks
        .where((week) => range.spendingOf(week).isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Money History"),
        backgroundColor: Colors.transparent,
        actions: const [RangeSelector()],
      ),
      body: shown.isEmpty
          ? const Center(child: Text("No Data Found"))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: shown.length,
              itemBuilder: (context, index) {
                final week = shown[index];
                final spending = range.spendingOf(week);
                final budget = (week["weekly_budget"] ?? 0).toDouble();
                final spent = getTotalSpent(spending);

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.72,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.28),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 4,
                        color: Colors.black12,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Week ${week["week_number"]} (${WeekUtils.rangeLabel(week["week_year"] ?? 2026, week["week_number"] ?? 1)})\n₹${spent.toStringAsFixed(0)} / ₹${budget.toStringAsFixed(0)}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),
                      const Divider(),
                      ...spending.map<Widget>((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(item["desc"] ?? ""),
                              Text(
                                "₹${item["amount"]}",
                                style: TextStyle(color: scheme.error),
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
    );
  }
}
