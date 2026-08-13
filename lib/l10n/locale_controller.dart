import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Langues prises en charge par l'application (§ Paramètres > Langue).
/// L'arabe utilise une mise en page RTL, gérée automatiquement par
/// [MaterialApp] dès lors que `locale` est positionné sur 'ar' — voir
/// SuiviChantiersApp dans main.dart, qui fournit déjà
/// GlobalMaterialLocalizations.delegate (via flutter_localizations) et sait
/// donc que 'ar' est une langue RTL sans configuration supplémentaire.
enum LangueApp {
  francais(Locale('fr')),
  anglais(Locale('en')),
  arabe(Locale('ar'));

  final Locale locale;
  const LangueApp(this.locale);

  static LangueApp depuisCode(String? code) => switch (code) {
        'en' => LangueApp.anglais,
        'ar' => LangueApp.arabe,
        _ => LangueApp.francais,
      };
}

/// Langue active de l'application — même pattern que ThemeController
/// (ValueNotifier écouté par MaterialApp.locale dans main.dart), pour que
/// changer la langue depuis l'écran Paramètres reconstruise immédiatement
/// toute l'app sans redémarrage.
///
/// Persistée via flutter_secure_storage (même mécanisme que SessionService)
/// pour que le choix de langue survive à la fermeture de l'application —
/// voir charger(), à appeler une fois au démarrage avant runApp().
class LocaleController {
  LocaleController._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _cleLangue = 'langue_app';

  /// Français par défaut tant que charger() n'a pas encore résolu la
  /// préférence stockée (comportement actuel de l'app avant ce changement).
  static final ValueNotifier<LangueApp> langue = ValueNotifier(LangueApp.francais);

  /// À appeler une fois au démarrage (voir main()), avant runApp() : relit
  /// la langue précédemment choisie, si l'utilisateur en a déjà sélectionné
  /// une sur cet appareil.
  static Future<void> charger() async {
    final code = await _storage.read(key: _cleLangue);
    langue.value = LangueApp.depuisCode(code);
  }

  /// Change la langue active et la persiste — voir écran Paramètres.
  static Future<void> definir(LangueApp nouvelleLangue) async {
    langue.value = nouvelleLangue;
    await _storage.write(key: _cleLangue, value: nouvelleLangue.locale.languageCode);
  }
}
