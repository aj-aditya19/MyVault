// Popup to add a text with a date, and an amount when needed.
import 'package:app/core/utils/streaks.dart';
import 'package:flutter/material.dart';

// This class holds what was typed in the popup.
class EntryInput {
  const EntryInput(this.text, this.date, this.amount);

  final String text;
  final DateTime date;
  final double? amount;
}

// This function opens the popup and returns the input, or null if cancelled.
Future<EntryInput?> showEntryDialog(
  BuildContext context, {
  required String title,
  required String hint,
  bool withAmount = false,
}) {
  var text = '';
  var amount = '';
  var date = DateTime.now();
  return showDialog<EntryInput>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: InputDecoration(labelText: hint),
                onChanged: (v) => text = v,
              ),
              if (withAmount)
                TextField(
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) => amount = v,
                ),
              TextButton.icon(
                icon: const Icon(Icons.event),
                label: Text(isoDay(date)),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => date = picked);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(amount.trim());
              if (text.trim().isEmpty) return;
              if (withAmount && (value == null || value <= 0)) return;
              Navigator.pop(context, EntryInput(text.trim(), date, value));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

// This function asks before deleting an entry.
Future<bool> confirmDelete(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;
