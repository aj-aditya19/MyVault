// Root widget: theme, login flow and app lifecycle.
import 'package:flutter/material.dart';
import 'package:app/Screens/Auth/auth_screen.dart';
import 'package:app/Screens/home_screen.dart';
import 'package:app/core/services/daily_reminder_service.dart';
import 'package:app/core/services/storage_service.dart';
import 'package:app/core/services/sync_manager.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  ThemeMode themeMode = ThemeMode.dark;
  bool isBootstrapping = true;
  bool showAuthGate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    bootstrapAppEntry();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  //Syncs data when the app is resumed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      DailyReminderService.schedule();
      SyncManager.forceSyncNow();
    }
  }

  //Whether to show login or home
  Future<void> bootstrapAppEntry() async {
    final session = await StorageService.readMap('app_session');
    final hasSeenEntryGate = session['entryChoiceMade'] == true;
    final shouldShowAuth = !SyncManager.isSignedIn && !hasSeenEntryGate;

    if (!mounted) return;
    setState(() {
      showAuthGate = shouldShowAuth;
      isBootstrapping = false;
    });
  }

  //Remember how you entered the app.
  Future<void> saveEntryChoice({required bool usedWithoutAccount}) async {
    final session = await StorageService.readMap('app_session');
    session['entryChoiceMade'] = true;
    session['usedWithoutAccount'] = usedWithoutAccount;
    session['updatedAt'] = DateTime.now().millisecondsSinceEpoch;
    await StorageService.write('app_session', session);
  }

  //Continues after a successful login.
  Future<void> completeLoginFlow() async {
    await saveEntryChoice(usedWithoutAccount: false);
    if (!mounted) return;
    setState(() {
      showAuthGate = false;
    });
  }

  Future<void> continueWithoutAccount() async {
    await saveEntryChoice(usedWithoutAccount: true);
    if (!mounted) return;
    setState(() {
      showAuthGate = false;
    });
  }

  void openLoginFromHome() {
    setState(() {
      showAuthGate = true;
    });
  }

  void setThemeMode(ThemeMode mode) {
    setState(() {
      themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isBootstrapping) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: themeMode,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: themeMode,
      home: showAuthGate
          ? AuthScreen(
              themeMode: themeMode,
              onThemeModeChanged: setThemeMode,
              allowSkip: true,
              onAuthSuccess: completeLoginFlow,
              onSkip: continueWithoutAccount,
            )
          : HomeScreen(
              themeMode: themeMode,
              onThemeModeChanged: setThemeMode,
              isSignedIn: SyncManager.isSignedIn,
              onLoginRequested: openLoginFromHome,
            ),
    );
  }
}
