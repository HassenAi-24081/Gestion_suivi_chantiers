import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/utilisateur.dart';

/// Session persistée : jetons + profil de l'utilisateur, tels que renvoyés
/// par [ApiService.login]/[ApiService.register] (ou renouvelés par
/// [ApiClient] via `/auth/refresh`).
class SessionPersistee {
  final String token;
  final String refreshToken;
  final Utilisateur utilisateur;

  const SessionPersistee({
    required this.token,
    required this.refreshToken,
    required this.utilisateur,
  });
}

/// Stockage sécurisé de la session d'authentification (connexion
/// automatique — voir SplashScreen).
///
/// Utilise `flutter_secure_storage`, qui s'appuie sur le Keystore Android
/// (via `EncryptedSharedPreferences`) et le Keychain iOS : contrairement au
/// cache SQLite ([LocalDb]), qui ne fait que refléter des données déjà
/// publiques côté serveur, les jetons d'authentification sont des secrets
/// et ne doivent jamais être écrits en clair sur le disque. Le jeton de
/// rafraîchissement en particulier a une durée de vie longue (30 jours par
/// défaut côté serveur) : c'est lui qui donne accès à de nouveaux access
/// tokens, donc à tout le compte, tant qu'il n'est pas révoqué — même
/// exigence de stockage que l'access token, pas moindre.
class SessionService {
  SessionService._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _cleToken = 'auth_token';
  static const _cleRefreshToken = 'auth_refresh_token';
  static const _cleUtilisateur = 'auth_utilisateur';

  /// Enregistre la session après une connexion réussie, une inscription,
  /// ou un rafraîchissement de jetons ([ApiClient]). Aucun écran n'a besoin
  /// de s'en soucier explicitement.
  static Future<void> enregistrerSession({
    required String token,
    required String refreshToken,
    required Utilisateur utilisateur,
  }) async {
    await Future.wait([
      _storage.write(key: _cleToken, value: token),
      _storage.write(key: _cleRefreshToken, value: refreshToken),
      _storage.write(
        key: _cleUtilisateur,
        value: json.encode(utilisateur.toJson()),
      ),
    ]);
  }

  /// Restaure la session stockée, ou `null` si l'utilisateur ne s'est
  /// jamais connecté (ou s'est déconnecté depuis) sur cet appareil.
  static Future<SessionPersistee?> chargerSession() async {
    final token = await _storage.read(key: _cleToken);
    final refreshToken = await _storage.read(key: _cleRefreshToken);
    final utilisateurBrut = await _storage.read(key: _cleUtilisateur);
    if (token == null || refreshToken == null || utilisateurBrut == null) {
      return null;
    }
    try {
      final utilisateur = Utilisateur.fromJson(
        json.decode(utilisateurBrut) as Map<String, dynamic>,
      );
      return SessionPersistee(
        token: token,
        refreshToken: refreshToken,
        utilisateur: utilisateur,
      );
    } catch (_) {
      // Format inattendu (ex. modèle modifié depuis) : on considère la
      // session invalide plutôt que de faire planter le démarrage.
      await effacerSession();
      return null;
    }
  }

  /// Efface complètement la session stockée (déconnexion).
  static Future<void> effacerSession() async {
    await Future.wait([
      _storage.delete(key: _cleToken),
      _storage.delete(key: _cleRefreshToken),
      _storage.delete(key: _cleUtilisateur),
    ]);
  }
}
