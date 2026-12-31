// Money you earned, saved with source and date.
import 'package:app/core/services/storage_service.dart';
import 'package:app/core/utils/date_range.dart';
import 'package:app/core/utils/streaks.dart';
import 'package:app/core/widgets/entry_dialog.dart';
import 'package:flutter/material.dart';

// This widget shows your earnings.
class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

// This class manages the earnings list.
class _EarningsScreenState extends State<EarningsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  // This function loads earnings when the screen opens.
  @override
  void initState() {
    super.initState();
    AppRange.selected.addListener(_refresh);
    _load();
  }

  // This function stops listening when the screen closes.
  @override
  void dispose() {
    AppRange.selected.removeListener(_refresh);
    super.dispose();
  }

  // This function redraws the screen.
  void _refresh() => setState(() {});

  // This function reads saved earnings.
  Future<void> _load() async {
    final data = await StorageService.readList('earnings');
    if (!mounted) return;
    setState(() {
      _items = data;
      _loading = false;
    });
  }

  // This function adds money you earned.
  Future<void> _add() async {
    final input = await showEntryDialog(
      context,
      title: 'Add earning',
      hint: 'Source',
      withAmount: true,
    );
    if (input == null) return;
    // Read again so nothing is lost if the tab was switched meanwhile.
    final items = await StorageService.readList('earnings');
    items.add({
      'id': '${DateTime.now().microsecondsSinceEpoch}',
      'source': input.text,
      'amount': input.amount,
      'date': isoDay(input.date),
    });
    await StorageService.write('earnings', items);
    if (mounted) setState(() => _items = items);
  }

  // This function deletes an earning after asking.
  Future<void> _delete(Map<String, dynamic> item) async {
    if (!await confirmDelete(context) || !mounted) return;
    setState(() => _items.remove(item));
    await StorageService.write('earnings', _items);
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final shown = _items.where((i) {
      final date = DateTime.tryParse('${i['date']}');
      return date != null && AppRange.selected.value.contains(date);
    }).toList()..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));

    return ListView(
      children: [
        FilledButton.icon(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Add earning'),
        ),
        for (final item in shown)
          Card(
            child: ListTile(
              title: Text('${item['source']}'),
              subtitle: Text('${item['date']}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('₹${(item['amount'] as num).toStringAsFixed(0)}'),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(item),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
