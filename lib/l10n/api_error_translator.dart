import 'package:flutter/widgets.dart';
import '../data/mock_data.dart';
import 'app_localizations.dart';

/// Traduit un [ApiException] reçu du backend vers la langue active de
/// l'application.
///
/// LIMITATION CONNUE : le backend Spring (GlobalExceptionHandler) renvoie
/// ses messages d'erreur en dur, toujours en français (voir
/// AuthService/AuthController), quelle que soit la langue de l'app cliente
/// — il ne connaît pas la préférence de langue de l'utilisateur. Plutôt que
/// d'afficher ces messages tels quels dans une app par ailleurs
/// multilingue, cette fonction reconnaît les messages d'erreur CONNUS
/// (par correspondance exacte) et les fait correspondre à la clé de
/// traduction appropriée. Un message non reconnu (nouveau message ajouté
/// côté backend sans mise à jour ici, erreur 500 générique, etc.) retombe
/// sur le message brut du serveur plutôt que de ne rien afficher — mieux
/// vaut un message en français qu'un message absent.
///
/// Solution long-terme préférable (hors scope de ce correctif ciblé) :
/// faire renvoyer par le backend des CODES d'erreur stables (ex.
/// "EMAIL_NOT_FOUND", "INVALID_CODE") plutôt que des messages déjà
/// formatés, et laisser exclusivement le client choisir le texte affiché
/// selon sa langue active.
String traduireErreurApi(BuildContext context, ApiException e) {
  final t = AppLocalizations.of(context);
  switch (e.message) {
    case "Aucun compte n'est associé à cette adresse email":
      return t.emailNotRegistered;
    case 'Code invalide ou expiré':
      return t.invalidOrExpiredCode;
    case 'Lien de réinitialisation invalide ou expiré':
      return t.invalidOrExpiredCode;
    case 'Email ou mot de passe incorrect':
      return t.invalidCredentials;
    case 'Ce compte a été désactivé':
      return t.accountDisabled;
    default:
      return e.message;
  }
}
