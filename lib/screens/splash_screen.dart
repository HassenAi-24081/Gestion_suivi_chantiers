import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../data/network_utils.dart';
import '../data/session_service.dart';
import '../l10n/app_localizations.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
import 'accueil_screen.dart';
import 'admin/admin_home_screen.dart';
import 'auth/login_screen.dart';

/// Écran de démarrage — affiché brièvement au lancement de l'app pendant
/// l'initialisation : vérification d'une session déjà ouverte (jeton +
/// profil stockés de façon sécurisée par [SessionService]) puis
/// redirection soit vers l'écran d'accueil adapté au rôle, soit vers la
/// connexion si aucune session valide n'est trouvée (§ Connexion
/// automatique).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    // Durée minimale d'affichage pour éviter un flash de l'écran de
    // démarrage sur les appareils/réseaux rapides.
    final delaiMinimal =
        Future<void>.delayed(const Duration(milliseconds: 900));

    final destination = await _resoudreDestination();

    await delaiMinimal;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  Future<Widget> _resoudreDestination() async {
    final session = await SessionService.chargerSession();
    if (session == null) return const LoginScreen();

    // Restaure l'état en mémoire tout de suite : si l'appel réseau
    // ci-dessous échoue faute de connexion, le reste de l'app (écrans,
    // repli sur cache SQLite) continue de fonctionner normalement en
    // mode hors ligne avec ce profil.
    ApiConfig.token = session.token;
    ApiConfig.refreshToken = session.refreshToken;
    ApiService.utilisateurCourant = session.utilisateur;

    try {
      // Vérifie que la session est toujours valide côté serveur et
      // rafraîchit au passage le profil (compteurs, éventuel changement de
      // rôle). Repose sur le repli-cache déjà intégré à fetchMonProfil :
      // hors ligne, elle réussit silencieusement depuis le cache local.
      await ApiService.fetchMonProfil();
      return _accueilPourRole(ApiService.utilisateurCourant!.role);
    } catch (e) {
      if (estErreurReseau(e)) {
        // Pas de réseau et rien en cache : on fait quand même confiance à
        // la session stockée plutôt que de forcer une reconnexion.
        return _accueilPourRole(session.utilisateur.role);
      }
      // Le serveur a explicitement rejeté la requête (ex. 401/404) : la
      // session est expirée ou invalide, on la supprime entièrement et on
      // redemande une connexion. Note : fetchMonProfil() passe par
      // [ApiClient], qui tente déjà un rafraîchissement automatique du
      // jeton sur 401 — si l'on arrive ici, c'est que ce rafraîchissement
      // a lui-même échoué (jeton de rafraîchissement expiré/invalide) et a
      // déjà effacé la session ; on s'assure simplement que l'état local
      // de cet écran est cohérent avant de rediriger.
      await SessionService.effacerSession();
      ApiConfig.token = null;
      ApiConfig.refreshToken = null;
      ApiService.utilisateurCourant = null;
      return const LoginScreen();
    }
  }

  /// Un Super Admin est redirigé vers l'interface d'administration dédiée
  /// (voir LoginScreen._seConnecter) ; tout autre rôle vers l'accueil de
  /// terrain habituel.
  Widget _accueilPourRole(RoleUtilisateur role) =>
      role == RoleUtilisateur.superAdmin
          ? const AdminHomeScreen()
          : const AccueilScreen();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 3),
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.construction_rounded,
                  color: Colors.black, size: 44),
            ),
            const SizedBox(height: 22),
            Text(
              t.appName,
              style: const TextStyle(
                  color: Colors.black,
                  fontSize: 24,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              t.appTagline,
              style: TextStyle(
                  color: Colors.black.withValues(alpha: 0.65), fontSize: 13.5),
            ),
            const Spacer(flex: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: i == 0 ? 1 : 0.35),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              t.loading,
              style: TextStyle(
                  color: Colors.black.withValues(alpha: 0.6), fontSize: 12.5),
            ),
            const SizedBox(height: 28),
            Text(
              // Chaîne non traduite intentionnellement : nom commercial +
              // numéro de version, identique dans toutes les langues.
              'v1.0.0 · BTP Mauritanie SA',
              style: TextStyle(
                  color: Colors.black.withValues(alpha: 0.4), fontSize: 11),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
