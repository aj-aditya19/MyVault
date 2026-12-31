// Side menu of the app.
import 'package:app/Screens/Journal/diary_screen.dart';
import 'package:app/Screens/Journal/wins_screen.dart';
import 'package:app/Screens/Journal/points_screen.dart';
import 'package:app/Screens/Journal/streak_screen.dart';
import 'package:flutter/material.dart';
import 'package:app/Screens/Project/projecthome_screen.dart';
import 'package:app/Screens/Quotes/quoteshome_screen.dart';
import 'package:app/Screens/Values/valueshome_screen.dart';
import 'package:app/Screens/Task/constant_goals_screen.dart';
import 'package:app/Other/license_screen.dart';
import 'package:app/Other/setting_screen.dart';
import 'package:app/core/widgets/pin_gate.dart';

// This widget shows the side menu.
class MyDrawer extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback? onLoggedOut;

  const MyDrawer({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    this.onLoggedOut,
  });

  // This function creates the state of this widget.
  @override
  State<MyDrawer> createState() => _MyDrawerState();
}

// This class manages the side menu.
class _MyDrawerState extends State<MyDrawer> {
  // This function opens the projects screen.
  Future<void> _openProjects() async {
    final unlocked = await ensureSectionUnlocked(
      context,
      sectionName: 'Projects',
    );
    if (!unlocked || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Projecthome()),
    );
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color.fromARGB(255, 59, 159, 182),
                  Color.fromARGB(255, 59, 159, 182),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  "Other Sectors",
                  style: TextStyle(
                    color: widget.themeMode == ThemeMode.dark
                        ? Colors.black
                        : Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  "Plan and track every area",
                  style: TextStyle(
                    color: widget.themeMode == ThemeMode.dark
                        ? const Color.fromARGB(255, 25, 25, 25)
                        : const Color.fromARGB(255, 211, 209, 209),
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            title: const Text("Projects"),
            onTap: _openProjects,
            leading: const Icon(Icons.folder_copy_outlined),
            trailing: Icon(
              Icons.lock_outline,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          ),
          ListTile(
            title: const Text("Quotes"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const Quoteshome()),
              );
            },
            leading: const Icon(Icons.format_quote_rounded),
          ),
          ListTile(
            title: const Text("Values"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const Valueshome()),
              );
            },
            leading: const Icon(Icons.workspace_premium_outlined),
          ),
          ListTile(
            title: const Text("Constant Goals"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ConstantGoalsScreen(),
                ),
              );
            },
            leading: const Icon(Icons.flag_circle_outlined),
          ),
          ListTile(
            title: const Text("My Diary"),
            leading: const Icon(Icons.book_outlined),
            onTap: () async {
              final unlocked = await ensureSectionUnlocked(
                context,
                sectionName: 'My Diary',
              );
              if (!unlocked || !context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DiaryScreen()),
              );
            },
          ),
          ListTile(
            title: const Text("Wins & Failures"),
            leading: const Icon(Icons.emoji_events_outlined),
            onTap: () async {
              final unlocked = await ensureSectionUnlocked(
                context,
                sectionName: 'Wins & Failures',
              );
              if (!unlocked || !context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const WinsScreen()),
              );
            },
          ),
          ListTile(
            title: const Text("My Points"),
            leading: const Icon(Icons.exposure_outlined),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PointsScreen()),
              );
            },
          ),
          ListTile(
            title: const Text("Streaks"),
            leading: const Icon(Icons.local_fire_department_outlined),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const StreakScreen()),
              );
            },
          ),
          Divider(),
          SwitchListTile.adaptive(
            secondary: Icon(
              widget.themeMode == ThemeMode.dark
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
            ),
            title: const Text("Dark Mode"),
            value: widget.themeMode == ThemeMode.dark,
            onChanged: (value) {
              widget.onThemeModeChanged(
                value ? ThemeMode.dark : ThemeMode.light,
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text("Settings"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingScreen(
                    themeMode: widget.themeMode,
                    onThemeModeChanged: widget.onThemeModeChanged,
                    onLoggedOut: widget.onLoggedOut,
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text("Licenses"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LicenseScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}
