// Home of the study section.
import 'package:app/core/widgets/section_summary.dart';
import 'package:flutter/material.dart';

import 'package:app/Other/section_tabs.dart';
import 'package:app/Screens/Study/study_log_screen.dart';
import 'package:app/Screens/Study/study_stats_screen.dart';

// This widget shows the study tabs.
class StudyHomeScreen extends StatefulWidget {
  const StudyHomeScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<StudyHomeScreen> createState() => _StudyHomeScreenState();
}

// This class keeps the selected study tab.
class _StudyHomeScreenState extends State<StudyHomeScreen> {
  int selectedIndex = 0;

  int _statsTick = 0;

  // This function refreshes the statistics after a session is saved.
  void _onSessionSaved() {
    setState(() => _statsTick++);
  }

  // This function returns the screens of the study tabs.
  List<Widget> get _screens => [
    StudyLogScreen(onSaved: _onSessionSaved),
    StudyStatsScreen(key: ValueKey('study-stats-$_statsTick')),
  ];

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          const SectionSummary(section: SummarySection.study),
          SectionTabs(
            labels: const ['Log', 'Stats'],
            icons: const [Icons.edit_note_rounded, Icons.insights_rounded],
            selectedIndex: selectedIndex,
            onChanged: (index) {
              if (index == 1) _onSessionSaved();
              setState(() => selectedIndex = index);
            },
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey(selectedIndex),
                child: _screens[selectedIndex],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
