// Top app bar with theme and schedule buttons.
import 'package:app/Screens/Schedule/schedule_screen.dart';
import 'package:flutter/material.dart';

// This widget shows the app bar at the top of the screen.
class Appbar extends StatelessWidget implements PreferredSizeWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool isSignedIn;
  final VoidCallback onLoginRequested;

  const Appbar({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.isSignedIn,
    required this.onLoginRequested,
  });

  // This function picks the next theme (system, light or dark).
  ThemeMode _nextThemeMode() {
    return themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  // This function returns the icon for the current theme.
  IconData _themeIcon() {
    return themeMode == ThemeMode.dark
        ? Icons.light_mode_rounded
        : Icons.dark_mode_rounded;
  }

  // This function opens the schedule screen.
  Future<void> _openSchedule(BuildContext context) async {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => 
    const ScheduleScreen()),
  );
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      title: Text(
        'MyVault',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: scheme.onSurface,
        ),
      ),
      actions: [
        if (!isSignedIn)
          IconButton(
            tooltip: 'Login',
            onPressed: onLoginRequested,
            icon: const Icon(Icons.login_rounded),
          ),
        IconButton(
          tooltip: 'Switch Theme',
          onPressed: () => onThemeModeChanged(_nextThemeMode()),
          icon: Icon(_themeIcon()),
        ),
        IconButton(
          tooltip: 'Schedule (locked)',
          onPressed: () => _openSchedule(context),
          icon: const Icon(Icons.calendar_month_rounded),
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  // This function tells Flutter the height of the app bar.
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
