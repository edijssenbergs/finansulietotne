import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/api_client.dart';
import 'themes/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.loadToken();
  runApp(AbonementuApp(loggedIn: ApiClient.token != null));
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
      home: loggedIn ? const HomeShell() : const WelcomeScreen(),
    );
  }
}