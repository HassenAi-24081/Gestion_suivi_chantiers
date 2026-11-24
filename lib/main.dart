import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'data/mock_data.dart';
import 'data/sync_service.dart';
import 'l10n/app_localizations.dart';
import 'l10n/locale_controller.dart';
import 'screens/auth/login_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

/// Clé de navigation globale : permet à [ApiService.onSessionExpiree]
/// (déclenché par [ApiClient] depuis la couche données, hors de tout
/// contexte d'écran) de ramener l'utilisateur à l'écran de connexion depuis
/// N'IMPORTE QUEL écran de l'application — pas seulement au démarrage
/// (déjà géré séparément par SplashScreen).
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://zccluycmjacwymrpqdek.supabase.co',
    publishableKey: 'sb_publishable_LGVem6UgYVFPUNE6laPiiQ_zqRHGkDw',
  );

  await initializeDateFormatting('fr_FR');
  await initializeDateFormatting('en_US');
  await initializeDateFormatting('ar');

  // Langue choisie par l'utilisateur (§ Paramètres > Langue), à charger
  // AVANT runApp() pour que le tout premier écran affiché (SplashScreen)
  // apparaisse déjà dans la bonne langue — voir LocaleController.
  await LocaleController.charger();

  // Session expirée (jeton de rafraîchissement expiré/invalide/révoqué,
  // constaté par ApiClient lors d'un appel API quelconque) : vide la pile
  // de navigation et revient à l'écran de connexion, où que se trouve
  // l'utilisateur au moment où cela se produit.
  ApiService.onSessionExpiree = () {
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  };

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
        return ValueListenableBuilder<LangueApp>(
          valueListenable: LocaleController.langue,
          builder: (context, langueApp, _) {
            return MaterialApp(
              navigatorKey: navigatorKey,
              onGenerateTitle: (context) => AppLocalizations.of(context).appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              // Langue active + RTL automatique pour l'arabe : MaterialApp
              // détermine la direction du texte (LTR/RTL) à partir de cette
              // locale via GlobalMaterialLocalizations — aucune autre
              // configuration n'est nécessaire pour que Directionality soit
              // correcte dans tout l'arbre de widgets (voir aussi
              // AppLocalizations.of(context).localeName si un écran a besoin
              // de connaître explicitement la langue active).
              locale: langueApp.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const SplashScreen(),
            );
          },
        );
      },
    );
  }
}
