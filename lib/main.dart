import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/api_client.dart';
import 'services/inactivity_guard.dart';
import 'themes/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.loadToken();
  runApp(AbonementuApp(loggedIn: ApiClient.token != null));
}

// Neaktivitātes laiks beidzies: izrakstām un parādām sākumekrānu
Future<void> _handleInactivityTimeout() async {
  await ApiClient.logout();
  navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute(builder: (context) => const WelcomeScreen()),
    (route) => false,
  );
  messengerKey.currentState?.showSnackBar(
    const SnackBar(
      content: Text('Tu tiki izrakstīts neaktivitātes dēļ. Piesakies vēlreiz.'),
    ),
  );
}

class AbonementuApp extends StatelessWidget {
  final bool loggedIn;

  const AbonementuApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Abonomentu sekotājs',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      builder: (context, child) => InactivityGuard(
        onTimeout: _handleInactivityTimeout,
        child: child ?? const SizedBox.shrink(),
      ),
      home: loggedIn ? const HomeShell() : const WelcomeScreen(),
    );
  }
}