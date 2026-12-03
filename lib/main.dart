import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'models/sample_data.dart';
import 'screens/login_page.dart';
import 'screens/main_navigation_page.dart';
import 'screens/reset_password_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();

  // Cek apakah sudah ada sesi login aktif di Supabase
  final initialUser =
      SupabaseConfig.isInitialized ? SupabaseConfig.client.auth.currentUser : null;
  isSignedInNotifier.value = initialUser != null;

  runApp(MyApp(
    initialScreen:
        initialUser != null ? const MainNavigationPage() : const LoginPage(),
  ));
}

class MyApp extends StatefulWidget {
  final Widget? initialScreen;

  const MyApp({super.key, this.initialScreen});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isInitialized) {
      _authSubscription =
          SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
        isSignedInNotifier.value = data.session != null;
        if (data.event == AuthChangeEvent.passwordRecovery) {
          _navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => const ResetPasswordPage()),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Findr',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.green,
          primary: AppColors.green,
          secondary: AppColors.green,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: AppColors.cream,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.cream,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: AppColors.ink),
          titleTextStyle: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      home: widget.initialScreen ?? const LoginPage(),
    );
  }
}
