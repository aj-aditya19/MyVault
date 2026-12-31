// Daily check-in form.
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/core/services/storage_service.dart';

// This widget shows the daily check-in.
class DailyCheckinScreen extends StatefulWidget {
  const DailyCheckinScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<DailyCheckinScreen> createState() => _DailyCheckinScreenState();
}

// This class manages the check-in data.
class _DailyCheckinScreenState extends State<DailyCheckinScreen> {
  final TextEditingController _studyHoursController = TextEditingController();
  final TextEditingController _exerciseController = TextEditingController();
  final TextEditingController _achievementController = TextEditingController();
  final TextEditingController _lossController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  Map<String, dynamic> _allCheckins = {};
  List<String> _constantGoals = [];
  Map<String, bool> _goalStatus = {};

  static const String _checkinBox = 'daily_checkin';
  static const String _goalsBox = 'constant_goals';

  // This function returns today's storage key.
  String get _today {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  // This function loads the check-in when the screen opens.
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // This function loads all check-in data.
  Future<void> _loadData() async {
    await _loadConstantGoals();
    await _loadCheckin();
  }

  // This function reads your daily goals.
  Future<void> _loadConstantGoals() async {
    try {
      final decoded = await StorageService.readMap(_goalsBox);
      final rawGoals = (decoded['goals'] as List?) ?? const [];
      _constantGoals = rawGoals
          .whereType<Map>()
          .map((g) => g['name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
    } catch (_) {
      _constantGoals = [];
    }
  }

  // This function reads today's check-in.
  Future<void> _loadCheckin() async {
    try {
      Map<String, dynamic> allCheckins = await StorageService.readMap(
        _checkinBox,
      );

      if (allCheckins.isEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final legacy = await StorageService.readLegacyPath(
          '${dir.path}/MyVault/daily_checkin.txt',
        );
        if (legacy is Map && legacy.isNotEmpty) {
          allCheckins = Map<String, dynamic>.from(legacy);
          await StorageService.write(_checkinBox, allCheckins);
        }
      }

      _allCheckins = allCheckins;

      final todayData = _allCheckins[_today] as Map<String, dynamic>?;
      if (todayData != null) {
        _studyHoursController.text = (todayData['study_hours'] ?? '')
            .toString();
        _exerciseController.text = (todayData['exercise_minutes'] ?? '')
            .toString();
        _achievementController.text = (todayData['achievement'] ?? '')
            .toString();
        _lossController.text = (todayData['loss'] ?? '').toString();
        _notesController.text = (todayData['notes'] ?? '').toString();

        final storedGoals = todayData['goals'] as Map<String, dynamic>? ?? {};
        _goalStatus = {
          for (final goal in _constantGoals) goal: (storedGoals[goal] == true),
        };
      } else {
        _goalStatus = {for (final goal in _constantGoals) goal: false};
      }

      setState(() {});
    } catch (_) {}
  }

  // This function saves today's check-in.
  Future<void> _saveCheckin() async {
    _allCheckins[_today] = {
      'study_hours': double.tryParse(_studyHoursController.text.trim()) ?? 0,
      'exercise_minutes': int.tryParse(_exerciseController.text.trim()) ?? 0,
      'achievement': _achievementController.text.trim(),
      'loss': _lossController.text.trim(),
      'notes': _notesController.text.trim(),
      'goals': _goalStatus,
      'saved_at': DateTime.now().toIso8601String(),
    };

    await StorageService.write(_checkinBox, _allCheckins);

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Daily check-in saved.')));
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Check-in')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveCheckin,
        icon: const Icon(Icons.save_outlined),
        label: const Text('Save'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: 'Today Metrics',
            child: Column(
              children: [
                _LabeledInput(
                  label: 'Study Hours',
                  hint: 'e.g. 5.5',
                  controller: _studyHoursController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 10),
                _LabeledInput(
                  label: 'Exercise Minutes',
                  hint: 'e.g. 45',
                  controller: _exerciseController,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Reflection',
            child: Column(
              children: [
                _LabeledInput(
                  label: 'Today Achievement',
                  hint: 'What did you do well today?',
                  controller: _achievementController,
                ),
                const SizedBox(height: 10),
                _LabeledInput(
                  label: 'Today Loss / Mistake',
                  hint: 'What did not go well?',
                  controller: _lossController,
                ),
                const SizedBox(height: 10),
                _LabeledInput(
                  label: 'Extra Notes',
                  hint: 'Anything else about today',
                  controller: _notesController,
                  maxLines: 3,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Constant Goals Completion',
            child: _constantGoals.isEmpty
                ? Text(
                    'No constant goals found. Add goals in Constant Goals screen.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  )
                : Column(
                    children: _constantGoals
                        .map(
                          (goal) => CheckboxListTile(
                            value: _goalStatus[goal] ?? false,
                            contentPadding: EdgeInsets.zero,
                            title: Text(goal),
                            onChanged: (value) {
                              setState(() {
                                _goalStatus[goal] = value ?? false;
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 88),
        ],
      ),
    );
  }
}

// This widget shows a titled card.
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

// This widget shows an input with a label.
class _LabeledInput extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final int maxLines;

  const _LabeledInput({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.maxLines = 1,
  });

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
