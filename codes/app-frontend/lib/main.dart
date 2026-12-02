import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/auth/login_screen.dart';
import 'services/auth_service.dart';
import 'services/dietary_watchlist_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
  }
  await Future.wait([
    AuthService().initialize(),
    ThemeController().initialize(),
    DietaryWatchlistService().initialize(),
  ]);
  runApp(const WillowApp());
}

class WillowApp extends StatefulWidget {
  const WillowApp({super.key});

  @override
  State<WillowApp> createState() => _WillowAppState();
}

class _WillowAppState extends State<WillowApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AuthService _auth = AuthService();
  final ThemeController _theme = ThemeController();
  late bool _wasAuthenticated;

  @override
  void initState() {
    super.initState();
    _wasAuthenticated = _auth.isAuthenticated;
    _auth.addListener(_handleAuthChanged);
    if (!_auth.isInitialized) {
      unawaited(_auth.initialize());
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_handleAuthChanged);
    super.dispose();
  }

  void _handleAuthChanged() {
    final nowAuthenticated = _auth.isAuthenticated;
    if (nowAuthenticated != _wasAuthenticated) {
      _wasAuthenticated = nowAuthenticated;
      // Pop any pushed screens (e.g. ProfileScreen, LoginScreen) when auth flips.
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_auth, _theme]),
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Willow - Food Safety Scanner',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: _theme.mode,
          home: _auth.isAuthenticated
              ? const MainNavigationScreen()
              : const LoginScreen(),
        );
      },
    );
  }
}
