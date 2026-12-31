// Home of the money section.
import 'package:app/Screens/Money/earnings_screen.dart';
import 'package:app/core/widgets/section_summary.dart';
import 'package:app/Other/section_tabs.dart';
import 'package:app/Screens/Money/account.dart';
import 'package:app/Screens/Money/weekly.dart';
import 'package:flutter/material.dart';

// This widget switches between weekly budget and accounts.
class Moneyhome extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  Moneyhome({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  // This function creates the state of this widget.
  @override
  State<Moneyhome> createState() => _MoneyhomeState();
}

// This class keeps the selected money tab.
class _MoneyhomeState extends State<Moneyhome> {
  int selectedIndex = 0;

  // This function returns the screens of the money tabs.
  List<Widget> get taskScreens => [
    Weekly(
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
    ),
    Account(
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
    ),
    const EarningsScreen(),
  ];

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(8),
      child: Column(
        children: [
          const SectionSummary(section: SummarySection.money),
          SectionTabs(
            labels: ["Weekly", "Accounts", "Earned"],
            icons: [
              Icons.insights_rounded,
              Icons.account_balance_wallet_rounded,
              Icons.savings_outlined,
            ],
            selectedIndex: selectedIndex,
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
          ),
          SizedBox(height: 8),
          Divider(height: 1),
          SizedBox(height: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey(selectedIndex),
                child: taskScreens[selectedIndex],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
