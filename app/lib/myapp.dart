// Root widget: theme, login flow and app lifecycle.
import 'package:flutter/material.dart';
import 'package:app/Screens/Auth/auth_screen.dart';
import 'package:app/Screens/home_screen.dart';
import 'package:app/core/services/daily_reminder_service.dart';
import 'package:app/core/services/storage_service.dart';
import 'package:app/core/services/sync_manager.dart';

// This widget is the root of the app.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  // This function creates the state of this widget.
  @override
  State<MyApp> createState() => _MyAppState();
}

// This class manages app wide state.
class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  ThemeMode _themeMode = ThemeMode.dark;
  bool _isBootstrapping = true;
  bool _showAuthGate = false;

  // This function prepares the app at launch.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrapAppEntry();
  }

  // This function stops listeners when the app closes.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // This function syncs data when the app is resumed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      DailyReminderService.schedule();

      SyncManager.forceSyncNow();
    }
  }

  // This function decides whether to show login or home.
  Future<void> _bootstrapAppEntry() async {
    final session = await StorageService.readMap('app_session');
    final hasSeenEntryGate = session['entryChoiceMade'] == true;
    final shouldShowAuth = !SyncManager.isSignedIn && !hasSeenEntryGate;

    if (!mounted) return;
    setState(() {
      _showAuthGate = shouldShowAuth;
      _isBootstrapping = false;
    });
  }

  // This function remembers how you entered the app.
  Future<void> _saveEntryChoice({required bool usedWithoutAccount}) async {
    final session = await StorageService.readMap('app_session');
    session['entryChoiceMade'] = true;
    session['usedWithoutAccount'] = usedWithoutAccount;
    session['updatedAt'] = DateTime.now().millisecondsSinceEpoch;
    await StorageService.write('app_session', session);
  }

  // This function continues after a successful login.
  Future<void> _completeLoginFlow() async {
    await _saveEntryChoice(usedWithoutAccount: false);
    if (!mounted) return;
    setState(() {
      _showAuthGate = false;
    });
  }

  // This function opens the app without login.
  Future<void> _continueWithoutAccount() async {
    await _saveEntryChoice(usedWithoutAccount: true);
    if (!mounted) return;
    setState(() {
      _showAuthGate = false;
    });
  }

  // This function opens login from the home screen.
  void _openLoginFromHome() {
    setState(() {
      _showAuthGate = true;
    });
  }

  // This function changes the theme.
  void _setThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    if (_isBootstrapping) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: _themeMode,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: _themeMode,
      home: _showAuthGate
          ? AuthScreen(
              themeMode: _themeMode,
              onThemeModeChanged: _setThemeMode,
              allowSkip: true,
              onAuthSuccess: _completeLoginFlow,
              onSkip: _continueWithoutAccount,
            )
          : HomeScreen(
              themeMode: _themeMode,
              onThemeModeChanged: _setThemeMode,
              isSignedIn: SyncManager.isSignedIn,
              onLoginRequested: _openLoginFromHome,
            ),
    );
  }
}
