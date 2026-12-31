import 'core/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'providers/app_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/biometric_lock_screen.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider()..init(),
      child: const MyLifeApp(),
    ),
  );
}

class MyLifeApp extends StatelessWidget {
  const MyLifeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    Widget home;
    if (app.isLoading) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (!app.isAuthenticated) {
      home = const AuthScreen();
    } else if (!app.isUnlocked && (app.user?['biometricEnabled'] ?? true)) {
      home = const BiometricLockScreen();
    } else {
      home = const MainShell();
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Life Space',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      home: home,
    );
  }
}