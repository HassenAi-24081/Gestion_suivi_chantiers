import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'data/sync_service.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://zccluycmjacwymrpqdek.supabase.co',
    publishableKey: 'sb_publishable_LGVem6UgYVFPUNE6laPiiQ_zqRHGkDw',
  );
  
  await initializeDateFormatting('fr_FR');

  // Démarre la détection de connectivité et la synchronisation
  // automatique en arrière-plan (§10.3) — ne bloque pas le démarrage de
  // l'app : si l'appareil est hors ligne dès le lancement, le bandeau
  // global le reflète dès que SyncService a fait son premier contrôle.
  unawaited(SyncService.instance.demarrer());

  runApp(const SuiviChantiersApp());
}

class SuiviChantiersApp extends StatelessWidget {
  const SuiviChantiersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Suivi des Chantiers',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          // locale: const Locale('fr', 'FR'),
          // supportedLocales: const [Locale('fr', 'FR')],
          home: const SplashScreen(),
        );
      },
    );
  }
}
