// Button to choose which dates are shown.
import 'package:app/core/utils/date_range.dart';
import 'package:flutter/material.dart';

// This widget shows the range menu.
class RangeSelector extends StatelessWidget {
  const RangeSelector({super.key});

  // This function applies the chosen range, asking for dates if needed.
  Future<void> _select(BuildContext context, RangeType type) async {
    if (type != RangeType.custom) {
      AppRange.selected.value = AppRange(type);
      return;
    }
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      AppRange.selected.value = AppRange(type, picked);
    }
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppRange>(
      valueListenable: AppRange.selected,
      builder: (context, range, _) => PopupMenuButton<RangeType>(
        tooltip: 'Choose range',
        onSelected: (type) => _select(context, type),
        itemBuilder: (_) => [
          for (final type in RangeType.values)
            PopupMenuItem(value: type, child: Text(type.label)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.date_range_rounded, size: 18),
              const SizedBox(width: 6),
              Text(range.label),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}
