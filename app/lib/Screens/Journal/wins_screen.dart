// Wins and failures, each saved with a date.
import 'package:app/core/services/storage_service.dart';
import 'package:app/core/utils/date_range.dart';
import 'package:app/core/utils/streaks.dart';
import 'package:app/core/widgets/entry_dialog.dart';
import 'package:app/core/widgets/range_selector.dart';
import 'package:flutter/material.dart';

// This widget shows the wins and failures tabs.
class WinsScreen extends StatefulWidget {
  const WinsScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<WinsScreen> createState() => _WinsScreenState();
}

// This class manages wins and failures.
class _WinsScreenState extends State<WinsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  // This function loads entries when the screen opens.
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

  // This function reads saved entries.
  Future<void> _load() async {
    final data = await StorageService.readList('wins_failures');
    if (!mounted) return;
    setState(() {
      _items = data;
      _loading = false;
    });
  }

  // This function adds a win or a failure.
  Future<void> _add(String type) async {
    final input = await showEntryDialog(
      context,
      title: type == 'win' ? 'Add a win' : 'Add a failure',
      hint: 'What happened?',
    );
    if (input == null || !mounted) return;
    setState(() {
      _items.add({
        'id': '${DateTime.now().microsecondsSinceEpoch}',
        'type': type,
        'text': input.text,
        'date': isoDay(input.date),
      });
    });
    await StorageService.write('wins_failures', _items);
  }

  // This function deletes an entry after asking.
  Future<void> _delete(Map<String, dynamic> item) async {
    if (!await confirmDelete(context) || !mounted) return;
    setState(() => _items.remove(item));
    await StorageService.write('wins_failures', _items);
  }

  // This function builds the list of one tab.
  Widget _list(String type) {
    final shown = _items.where((i) {
      final date = DateTime.tryParse('${i['date']}');
      return i['type'] == type &&
          date != null &&
          AppRange.selected.value.contains(date);
    }).toList()..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        FilledButton.icon(
          onPressed: () => _add(type),
          icon: const Icon(Icons.add),
          label: Text(type == 'win' ? 'Add win' : 'Add failure'),
        ),
        const SizedBox(height: 8),
        Text('Total: ${shown.length}', textAlign: TextAlign.center),
        for (final item in shown)
          Card(
            child: ListTile(
              title: Text('${item['text']}'),
              subtitle: Text('${item['date']}'),
              trailing: IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(item),
              ),
            ),
          ),
      ],
    );
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wins & Failures'),
          actions: const [RangeSelector()],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Wins'),
              Tab(text: 'Failures'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(children: [_list('win'), _list('failure')]),
      ),
    );
  }
}
