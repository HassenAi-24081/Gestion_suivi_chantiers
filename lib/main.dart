import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/auth/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  runApp(const SuiviChantiersApp());
}

class SuiviChantiersApp extends StatelessWidget {
  const SuiviChantiersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Suivi des Chantiers',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // locale: const Locale('fr', 'FR'),
      // supportedLocales: const [Locale('fr', 'FR')],
      home: const LoginScreen(),
    );
  }
}
