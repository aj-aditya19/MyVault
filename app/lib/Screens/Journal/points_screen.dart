// Shows the plus and negative points written in assets/points.json.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// This widget shows the points screen.
class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key});

  // This function reads the JSON file.
  Future<Map<String, dynamic>> _load() async {
    final text = await rootBundle.loadString('assets/points.json');
    return Map<String, dynamic>.from(jsonDecode(text));
  }

  // This function builds one list of points with its total.
  List<Widget> _group(String title, List items, String sign, Color color) {
    final total = items.fold<num>(0, (sum, i) => sum + (i['points'] ?? 0));
    return [
      ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: Text('$sign$total', style: TextStyle(color: color)),
      ),
      for (final item in items)
        Card(
          child: ListTile(
            title: Text('${item['title']}'),
            trailing: Text(
              '$sign${item['points'] ?? 0}',
              style: TextStyle(color: color),
            ),
          ),
        ),
    ];
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Points')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _load(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not read points.json'));
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              ..._group('Plus points', data['plus'] ?? [], '+', Colors.green),
              ..._group(
                'Negative points',
                data['negative'] ?? [],
                '-',
                Colors.red,
              ),
            ],
          );
        },
      ),
    );
  }
}
