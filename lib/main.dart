import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://zccluycmjacwymrpqdek.supabase.co',
    publishableKey: 'sb_publishable_LGVem6UgYVFPUNE6laPiiQ_zqRHGkDw',
  );
  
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
      home: const SplashScreen(),
    );
  }
}
