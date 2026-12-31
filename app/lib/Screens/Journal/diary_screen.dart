// Diary: write about your day. One entry is saved per date.
import 'package:app/core/services/storage_service.dart';
import 'package:app/core/utils/streaks.dart';
import 'package:flutter/material.dart';

// This widget shows the diary.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

// This class manages the diary entries.
class _DiaryScreenState extends State<DiaryScreen> {
  final _text = TextEditingController();
  Map<String, dynamic> _entries = {};
  String _day = isoDay(DateTime.now());
  bool _loading = true;

  // This function loads the diary when the screen opens.
  @override
  void initState() {
    super.initState();
    _load();
  }

  // This function frees the text controller.
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  // This function reads saved entries.
  Future<void> _load() async {
    final data = await StorageService.readMap('diary');
    if (!mounted) return;
    setState(() {
      _entries = data;
      _text.text = data[_day]?['text'] ?? '';
      _loading = false;
    });
  }

  // This function saves the entry of the selected day.
  Future<void> _save() async {
    final value = _text.text.trim();
    setState(() {
      if (value.isEmpty) {
        _entries.remove(_day);
      } else {
        _entries[_day] = {
          'text': value,
          'updatedAt': DateTime.now().toIso8601String(),
        };
      }
    });
    await StorageService.write('diary', _entries);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Diary saved')));
  }

  // This function opens the entry of another day.
  void _open(String day) {
    setState(() {
      _day = day;
      _text.text = _entries[day]?['text'] ?? '';
    });
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final days = _entries.keys.toList()..sort((a, b) => b.compareTo(a));
    final today = isoDay(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('My Diary')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  _day == today ? 'Today, $_day' : _day,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _text,
                  minLines: 8,
                  maxLines: null,
                  decoration: const InputDecoration(
                    hintText: 'Write about your day...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: _save, child: const Text('Save')),
                if (_day != today)
                  TextButton(
                    onPressed: () => _open(today),
                    child: const Text('Back to today'),
                  ),
                const Divider(height: 32),
                for (final day in days)
                  Card(
                    child: ListTile(
                      title: Text(day),
                      subtitle: Text(
                        '${_entries[day]['text']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _open(day),
                    ),
                  ),
              ],
            ),
    );
  }
}
