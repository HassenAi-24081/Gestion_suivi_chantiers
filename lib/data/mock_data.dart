import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/alerte.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/demande_entreprise.dart';
import '../models/depense.dart';
import '../models/entreprise.dart';
import '../models/photo_chantier.dart';
import '../models/rapport_journalier.dart';
import '../models/tache.dart';
import '../models/utilisateur.dart';
import '../models/utilisateur_detail.dart';
import '../theme/app_theme.dart' show SyncStatus;
import 'local_db.dart';
import 'network_utils.dart';
import 'session_service.dart';

/// Configuration et bas niveau HTTP partagés par tous les appels API.
///
/// `baseUrl` cible l'émulateur Android (`10.0.2.2` redirige vers `localhost`
/// de la machine hôte, où tourne le backend Spring Boot sur le port 8081 —
/// voir api/backend/src/main/resources/application.properties). Sur un
/// appareil physique ou iOS, remplacer par l'adresse IP réelle du serveur.
///
/// L'API est protégée par access token JWT (§16.1) : chaque requête (hors
/// /api/auth/**) doit porter l'en-tête `Authorization: Bearer <token>` —
/// voir [ApiService.token]/[headers]. Un access token expiré est
/// automatiquement renouvelé via [refreshToken] par [ApiClient], de façon
/// transparente pour l'appelant.
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://10.129.121.95:8081/api';

  /// Access token JWT courant, de courte durée de vie — renseigné après
  /// [ApiService.login]/[ApiService.register], et renouvelé automatiquement
  /// par [ApiClient] lorsqu'il expire.
  static String? token;

  /// Jeton de rafraîchissement courant (longue durée de vie), échangé par
  /// [ApiClient] contre un nouvel access token via `POST /auth/refresh`
  /// quand ce dernier a expiré. `null` tant qu'aucune connexion n'a eu
  /// lieu, ou après une déconnexion / un rafraîchissement définitivement
  /// refusé par le serveur.
  static String? refreshToken;

  static Map<String, String> get headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
}

/// Exception levée pour toute réponse HTTP en erreur (4xx/5xx), avec le
/// message renvoyé par GlobalExceptionHandler côté backend quand disponible.
class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

dynamic _decodeBody(http.Response response) {
  if (response.statusCode >= 200 && response.statusCode < 300) {
    if (response.body.isEmpty) return null;
    return json.decode(utf8.decode(response.bodyBytes));
  }

  String message = 'Erreur ${response.statusCode}';
  try {
    final body = json.decode(utf8.decode(response.bodyBytes));
    if (body is Map && body['message'] != null) {
      message = body['message'] as String;
    }
  } catch (_) {
    // corps non-JSON (ex. erreur 500 brute) : on garde le message générique
  }
  throw ApiException(response.statusCode, message);
}

/// Enrobe `package:http` pour TOUTES les requêtes vers des routes
/// authentifiées (tout /api/** hors /api/auth/**, voir SecurityConfig côté
/// backend) : quand une requête échoue en 401 parce que l'access token a
/// expiré, [ApiClient] échange automatiquement le jeton de rafraîchissement
/// contre un nouveau couple de jetons (`POST /auth/refresh`) puis rejoue la
/// requête d'origine UNE fois — aucun appelant (écrans, [ApiService]) n'a
/// besoin de s'en soucier, exactement comme la connexion automatique déjà
/// gérée par [SessionService]/[SplashScreen].
///
/// Les routes /api/auth/** elles-mêmes (login, register, mot de passe
/// oublié) n'utilisent JAMAIS ce client : voir [ApiService.login] et
/// consorts, qui appellent `http` directement.
class ApiClient {
  ApiClient._();

  /// Mutualise les rafraîchissements concurrents : si plusieurs requêtes
  /// échouent en 401 au même instant (ex. plusieurs appels réseau lancés en
  /// parallèle par un écran), une seule d'entre elles déclenche l'appel à
  /// `/auth/refresh` — les autres attendent son résultat au lieu d'en
  /// déclencher chacune un, ce qui invaliderait (rotation, voir
  /// RefreshTokenService côté backend) le jeton utilisé par les précédentes.
  static Future<bool>? _rafraichissementEnCours;

  static Future<http.Response> get(Uri url, {Map<String, String>? headers}) =>
      _avecRafraichissement(
          () => http.get(url, headers: _headersAJour(headers)));

  static Future<http.Response> post(Uri url,
          {Map<String, String>? headers, Object? body}) =>
      _avecRafraichissement(
          () => http.post(url, headers: _headersAJour(headers), body: body));

  static Future<http.Response> put(Uri url,
          {Map<String, String>? headers, Object? body}) =>
      _avecRafraichissement(
          () => http.put(url, headers: _headersAJour(headers), body: body));

  static Future<http.Response> patch(Uri url,
          {Map<String, String>? headers, Object? body}) =>
      _avecRafraichissement(
          () => http.patch(url, headers: _headersAJour(headers), body: body));

  static Future<http.Response> delete(Uri url,
          {Map<String, String>? headers, Object? body}) =>
      _avecRafraichissement(
          () => http.delete(url, headers: _headersAJour(headers), body: body));

  /// Recalcule l'en-tête `Authorization` à partir du jeton COURANT à
  /// chaque exécution effective de la requête (donc aussi lors du rejeu
  /// après rafraîchissement dans [_avecRafraichissement]).
  ///
  /// Correctif : tous les appelants de ce fichier passent explicitement
  /// `headers: ApiConfig.headers` (plutôt que de laisser le paramètre à
  /// `null`). Cette carte est évaluée une seule fois, AVANT tout appel
  /// réseau — donc avant qu'un éventuel rafraîchissement de jeton (déclenché
  /// par un 401 sur cette même requête) ait pu se produire. Si l'on se
  /// contentait de renvoyer ce `headers` figé tel quel (`headers ??
  /// ApiConfig.headers` ne retombe alors jamais sur la branche de droite,
  /// puisque `headers` n'est jamais `null`), la requête rejouée après
  /// rafraîchissement renverrait l'ancien access token expiré : le
  /// rafraîchissement réussirait pour rien, la requête rejouée échouerait
  /// à nouveau en 401, et [ApiService.onSessionExpiree] finirait par
  /// déconnecter l'utilisateur malgré une session en réalité valide (bug
  /// particulièrement visible juste après une reconnexion réseau, quand
  /// l'access token a expiré pendant la coupure).
  static Map<String, String> _headersAJour(Map<String, String>? headers) {
    final resultat = Map<String, String>.from(headers ?? ApiConfig.headers);
    if (ApiConfig.token != null) {
      resultat['Authorization'] = 'Bearer ${ApiConfig.token}';
    } else {
      resultat.remove('Authorization');
    }
    return resultat;
  }

  static Future<http.Response> _avecRafraichissement(
    Future<http.Response> Function() requete,
  ) async {
    final reponse = await requete();

    // Pas un 401, ou pas de jeton de rafraîchissement disponible (jamais
    // connecté / déjà déconnecté) : rien à tenter, on renvoie tel quel —
    // l'appelant lève ApiException via _decodeBody comme d'habitude.
    if (reponse.statusCode != 401 || ApiConfig.refreshToken == null) {
      return reponse;
    }

    final succes = await _rafraichir();
    if (!succes) {
      // Rafraîchissement impossible (jeton de rafraîchissement expiré/
      // invalide, ou compte désactivé entre-temps) : la session a déjà été
      // effacée par [_rafraichir] et [ApiService.onSessionExpiree] a déjà
      // été notifié. On renvoie le 401 d'origine à l'appelant.
      return reponse;
    }

    // Rejoue la requête d'origine : _headersAJour() relit ApiConfig.token,
    // désormais à jour, à cette nouvelle exécution de `requete()`.
    return requete();
  }

  static Future<bool> _rafraichir() {
    return _rafraichissementEnCours ??= _rafraichirImpl().whenComplete(() {
      _rafraichissementEnCours = null;
    });
  }

  static Future<bool> _rafraichirImpl() async {
    final refreshToken = ApiConfig.refreshToken;
    if (refreshToken == null) return false;

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/refresh'),
        headers: const {'Content-Type': 'application/json'},
        body: json.encode({'refreshToken': refreshToken}),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        // Refus explicite du serveur (401 : jeton expiré/invalide/révoqué,
        // ou compte désactivé — voir AuthService#rafraichir côté backend) :
        // la session ne peut plus être renouvelée automatiquement.
        await _effacerSessionExpiree();
        return false;
      }

      final body =
          json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final nouvelAccessToken = body['accessToken'] as String?;
      final nouveauRefreshToken = body['refreshToken'] as String?;
      if (nouvelAccessToken == null || nouveauRefreshToken == null) {
        await _effacerSessionExpiree();
        return false;
      }

      ApiConfig.token = nouvelAccessToken;
      ApiConfig.refreshToken = nouveauRefreshToken;
      if (ApiService.utilisateurCourant != null) {
        await SessionService.enregistrerSession(
          token: nouvelAccessToken,
          refreshToken: nouveauRefreshToken,
          utilisateur: ApiService.utilisateurCourant!,
        );
      }
      return true;
    } catch (e) {
      // Coupure réseau pendant le rafraîchissement : PAS une session
      // expirée, juste un appareil hors ligne. On ne détruit rien — la
      // session redeviendra utilisable dès le retour du réseau.
      if (estErreurReseau(e)) return false;
      await _effacerSessionExpiree();
      return false;
    }
  }

  /// Jeton de rafraîchissement définitivement invalide/expiré (réponse
  /// explicite du serveur, jamais une coupure réseau) : la session ne peut
  /// plus être renouvelée automatiquement. Efface tout état local et
  /// prévient l'UI via [ApiService.onSessionExpiree] pour un retour
  /// immédiat à l'écran de connexion, quel que soit l'écran actuellement
  /// affiché — pas seulement au démarrage (voir SplashScreen).
  static Future<void> _effacerSessionExpiree() async {
    ApiConfig.token = null;
    ApiConfig.refreshToken = null;
    ApiService.utilisateurCourant = null;
    await SessionService.effacerSession();
    ApiService.onSessionExpiree?.call();
  }
}

/// Client API du backend Spring Boot (`api/backend/`). Remplace l'ancienne
/// classe `MockData` : chaque ancienne propriété statique en mémoire
/// (`chantiers`, `taches`, ...) devient une méthode `Future<...>` qui
/// interroge le serveur. Voir api/backend/README.md pour le détail des
/// endpoints et du contrat JSON.
class ApiService {
  ApiService._();

  /// Appelé par [ApiClient] quand une session ne peut plus être renouvelée
  /// (jeton de rafraîchissement expiré/invalide/révoqué). Renseigné par le
  /// widget racine de l'application (voir main.dart) pour ramener
  /// l'utilisateur à l'écran de connexion depuis n'importe quel écran,
  /// sans que ce fichier n'ait besoin de connaître les écrans de l'UI.
  static void Function()? onSessionExpiree;

  // ---------------- Lecture avec repli sur le cache local (§10.1) ----------------
  //
  // ApiService joue ici le rôle de "Repository" du schéma de conception
  // (UI -> Repository -> {API Service, Base locale SQLite}) : chaque
  // méthode de lecture tente d'abord le réseau puis, seulement en cas
  // d'échec réseau (pas d'échec applicatif — voir [estErreurReseau]),
  // retombe sur la dernière copie connue conservée dans SQLite via
  // [LocalDb]. Une écriture réseau réussie rafraîchit systématiquement le
  // cache pour la prochaine coupure. Aucun appelant (écrans) n'a besoin
  // d'être modifié : la bascule est transparente.
  /// [requete] exécute l'appel HTTP et décode la réponse (via [_decodeBody])
  /// en JSON brut ; [construire] transforme ce JSON (qu'il vienne du réseau
  /// ou du cache) en objets Dart — typiquement le même code que
  /// `body.map(Modele.fromJson)` déjà utilisé partout ailleurs dans ce
  /// fichier. Cacher le JSON brut plutôt qu'un objet déjà reconstruit évite
  /// toute divergence avec `fromJson`/`toRequestJson` (qui n'ont pas
  /// forcément le même contrat).
  static Future<T> _avecReplisCache<T>({
    required String cle,
    required Future<http.Response> Function() requete,
    required T Function(dynamic corpsJson) construire,
  }) async {
    try {
      final response = await requete();
      final corps = _decodeBody(response);
      unawaited(LocalDb.instance
          .cacheSet(cle, json.encode(corps))
          .catchError((_) {}));
      return construire(corps);
    } catch (e) {
      if (!estErreurReseau(e)) rethrow;
      final brut = await LocalDb.instance.cacheGet(cle);
      if (brut == null) rethrow;
      return construire(json.decode(brut));
    }
  }

  /// Traduit le statut d'une file d'attente locale en [SyncStatus] affiché
  /// à l'écran (voir RapportJournalier.statutSync / ChantierDetailScreen).
  static SyncStatus _statutSyncPourFile(String statutFile) {
    switch (statutFile) {
      case QueueStatus.syncing:
        return SyncStatus.syncing;
      case QueueStatus.error:
        return SyncStatus.error;
      default:
        return SyncStatus.offline;
    }
  }

  /// Fusionne une liste reçue du serveur (ou du cache) avec les créations
  /// faites hors ligne et pas encore synchronisées pour ce chantier, afin
  /// qu'elles apparaissent immédiatement dans les listes (§10.1 "voir les
  /// données déjà chargées") sans attendre la synchronisation. Les entrées
  /// locales sont placées en tête (les plus récentes) et leur `statutSync`
  /// reflète l'état réel de la file (hors ligne / en cours / erreur).
  static Future<List<T>> _fusionnerCreationsLocales<T>({
    required List<T> distants,
    required String dataType,
    required String chantierId,
    required T Function(Map<String, dynamic> displayJson) depuisDisplay,
  }) async {
    final enAttente = await LocalDb.instance
        .enAttentePourChantier(dataType: dataType, chantierId: chantierId);
    final locaux = enAttente
        .where(
            (it) => it.action == QueueAction.create && it.displayJson != null)
        .map((it) => depuisDisplay({
              ...it.displayJson!,
              'statutSync': _statutSyncPourFile(it.status).name,
            }))
        .toList();
    return [...locaux, ...distants];
  }

  /// Utilisateur connecté, mis en cache après [login]/[register]. `null`
  /// tant qu'aucune connexion n'a eu lieu dans la session courante.
  static Utilisateur? utilisateurCourant;

  static Future<Utilisateur> login(String email, String motDePasse) async {
    // Requête d'authentification publique : appel HTTP direct, jamais via
    // [ApiClient] (qui déclenche un rafraîchissement automatique sur 401 —
    // logique sans objet ici, et à éviter le temps d'obtenir un premier
    // jeton).
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/login'),
      headers: ApiConfig.headers,
      body: json.encode({'email': email, 'motDePasse': motDePasse}),
    );
    final body = _decodeBody(response) as Map<String, dynamic>;
    ApiConfig.token = body['accessToken'] as String?;
    ApiConfig.refreshToken = body['refreshToken'] as String?;
    utilisateurCourant = Utilisateur.fromJson(body['utilisateur']);
    // Connexion automatique (voir SplashScreen) : la session n'est
    // persistée que si les deux jetons ont bien été renvoyés.
    if (ApiConfig.token != null && ApiConfig.refreshToken != null) {
      await SessionService.enregistrerSession(
        token: ApiConfig.token!,
        refreshToken: ApiConfig.refreshToken!,
        utilisateur: utilisateurCourant!,
      );
    }
    return utilisateurCourant!;
  }

  static Future<Utilisateur> register({
    required String nom,
    String prenom = '',
    required String email,
    String telephone = '',
    required String motDePasse,
    required RoleUtilisateur role,
    required String entrepriseId,
  }) async {
    // Publique, comme login() ci-dessus : appel direct, pas via [ApiClient].
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register'),
      headers: ApiConfig.headers,
      body: json.encode({
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
        'motDePasse': motDePasse,
        'role': role.name,
        'entrepriseId': entrepriseId,
      }),
    );
    final body = _decodeBody(response) as Map<String, dynamic>;
    ApiConfig.token = body['accessToken'] as String?;
    ApiConfig.refreshToken = body['refreshToken'] as String?;
    utilisateurCourant = Utilisateur.fromJson(body['utilisateur']);
    if (ApiConfig.token != null && ApiConfig.refreshToken != null) {
      await SessionService.enregistrerSession(
        token: ApiConfig.token!,
        refreshToken: ApiConfig.refreshToken!,
        utilisateur: utilisateurCourant!,
      );
    }
    return utilisateurCourant!;
  }

  /// Écran "Ajouter un utilisateur" (Admin Entreprise / Super Admin) —
  /// DISTINCT de [register], l'auto-inscription publique.
  ///
  /// Appelle `POST /api/utilisateurs`, une route AUTHENTIFIÉE gardée par
  /// ENTREPRISE_UTILISATEURS_GERER/UTILISATEURS_GERER_GLOBAL côté serveur
  /// (voir UtilisateurController#creer), qui ne renvoie qu'un profil — pas
  /// de jeton JWT. Contrairement à [register], cette méthode ne touche
  /// donc JAMAIS [ApiConfig.token] ni [utilisateurCourant] : la session de
  /// l'administrateur qui crée le compte reste intacte, ce qui corrige le
  /// bug où créer un utilisateur déconnectait l'Admin Entreprise pour le
  /// remplacer par le compte fraîchement créé.
  ///
  /// Le mot de passe temporaire n'est pas fourni ici : il est généré et
  /// haché côté serveur, puis envoyé par e-mail au nouvel utilisateur
  /// (voir UtilisateurService#creer / EmailService#envoyerCreationCompteUtilisateur).
  static Future<Utilisateur> creerUtilisateur({
    required String nom,
    String prenom = '',
    required String email,
    String telephone = '',
    required RoleUtilisateur role,
    required String entrepriseId,
  }) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs'),
      headers: ApiConfig.headers,
      body: json.encode({
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
        'role': role.name,
        'entrepriseId': entrepriseId,
      }),
    );
    final body = _decodeBody(response) as Map<String, dynamic>;
    return Utilisateur.fromJson(body);
  }

  /// Écran "Fiche utilisateur" (Admin Entreprise / Super Admin) : supprime
  /// définitivement un compte. Appelle `DELETE /api/utilisateurs/{id}`,
  /// gardée par ENTREPRISE_UTILISATEURS_GERER/UTILISATEURS_GERER_GLOBAL et
  /// par l'isolation multi-entreprise côté serveur (voir
  /// UtilisateurService#supprimer / EntrepriseGuard) — un Admin Entreprise
  /// ne peut donc supprimer que les utilisateurs de sa propre entreprise,
  /// quoi que l'appelant transmette ici.
  static Future<void> supprimerUtilisateur(String id) async {
    final response = await ApiClient.delete(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$id'),
      headers: ApiConfig.headers,
    );
    _decodeBody(response);
  }

  /// Déconnexion : révoque le jeton de rafraîchissement côté serveur (pour
  /// qu'il ne puisse plus être échangé contre de nouveaux access tokens —
  /// voir AuthController#deconnecter), PUIS efface l'état en mémoire ET la
  /// session persistée sur l'appareil (jeton + profil chiffrés — voir
  /// [SessionService]) dans tous les cas, y compris si l'appel serveur
  /// échoue (pas de réseau, jeton déjà expiré...) : la déconnexion côté
  /// appareil doit toujours réussir, un prochain démarrage doit toujours
  /// retomber sur l'écran de connexion.
  static Future<void> deconnecter() async {
    final refreshToken = ApiConfig.refreshToken;
    if (refreshToken != null) {
      try {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/logout'),
          headers: ApiConfig.headers,
          body: json.encode({'refreshToken': refreshToken}),
        );
      } catch (_) {
        // Best-effort : une déconnexion hors ligne reste une déconnexion
        // locale valide (voir ci-dessous).
      }
    }
    utilisateurCourant = null;
    ApiConfig.token = null;
    ApiConfig.refreshToken = null;
    await SessionService.effacerSession();
  }

  /// Étape 1/3 de l'écran « Mot de passe oublié » : demande l'envoi d'un
  /// code à 6 chiffres à `email`. Lève désormais [ApiException] (404) si
  /// l'adresse n'est associée à aucun compte — voir
  /// AuthController#motDePasseOublie côté backend (§ vérification de
  /// l'email avant tout envoi).
  static Future<void> demanderReinitialisationMotDePasse(String email) async {
    // Publique (voir login()) : appel direct, pas via [ApiClient].
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/mot-de-passe-oublie'),
      headers: ApiConfig.headers,
      body: json.encode({'email': email}),
    );
    _decodeBody(response);
  }

  /// Étape 2/3 : vérifie le code à 6 chiffres reçu par email. En cas de
  /// succès, retourne un `resetToken` à courte durée de vie (10 min, usage
  /// unique) que l'écran « Nouveau mot de passe » (étape 3) devra fournir
  /// — ni l'email ni le code ne sont plus nécessaires après cette étape.
  static Future<String> verifierCodeReinitialisation({
    required String email,
    required String code,
  }) async {
    // Publique (voir login()) : appel direct, pas via [ApiClient].
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/verifier-code-reinitialisation'),
      headers: ApiConfig.headers,
      body: json.encode({'email': email, 'code': code}),
    );
    final corps = _decodeBody(response) as Map<String, dynamic>;
    return corps['resetToken'] as String;
  }

  /// Étape 3/3 : pose le nouveau mot de passe à partir du `resetToken`
  /// obtenu à l'étape 2 — écran totalement indépendant de la saisie du
  /// code (§ sécurité, séparation Vérification du code / Réinitialisation).
  static Future<void> reinitialiserMotDePasse({
    required String resetToken,
    required String nouveauMotDePasse,
  }) async {
    // Publique (voir login()) : appel direct, pas via [ApiClient].
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/reinitialiser-mot-de-passe'),
      headers: ApiConfig.headers,
      body: json.encode({
        'resetToken': resetToken,
        'nouveauMotDePasse': nouveauMotDePasse,
      }),
    );
    _decodeBody(response);
  }

  // ---------------- Entreprises ----------------

  /// Informations de base d'une entreprise (nom, email, adresse,
  /// téléphone) — utilisé par l'écran Profil pour afficher "Mon
  /// entreprise". Le backend n'autorise cette lecture qu'à l'entreprise
  /// elle-même (tout utilisateur consultant SA PROPRE entreprise) ou à la
  /// gestion plateforme (Super Admin) — voir EntrepriseService#obtenirParId.
  static Future<Entreprise> fetchEntrepriseById(String id) async {
    final response = await ApiClient.get(
      Uri.parse('${ApiConfig.baseUrl}/entreprises/$id'),
      headers: ApiConfig.headers,
    );
    return Entreprise.fromJson(_decodeBody(response));
  }

  // ---------------- Demandes de création d'entreprise ----------------
  //
  // Flux d'inscription public : dépôt d'une demande (aucune
  // Entreprise/Utilisateur n'existe encore), puis approbation ou rejet par
  // un Super Admin (voir AdminEntrepriseQueueScreen). À l'approbation, le
  // backend crée l'Entreprise et le compte ADMIN_ENTREPRISE, envoie les
  // identifiants temporaires par e-mail au responsable, et supprime la
  // demande — voir DemandeEntrepriseService côté backend.

  /// Dépôt public d'une demande de création d'entreprise (document déjà
  /// téléversé sur Firebase Storage — voir StorageService). Démarre au
  /// statut EN_ATTENTE.
  static Future<DemandeEntreprise> creerDemandeEntreprise({
    required String nomEntreprise,
    String adresse = '',
    String telephone = '',
    required String contactEmail,
    required String responsableNom,
    String responsablePrenom = '',
    String responsableNumero = '',
    required String responsableEmail,
    required String documentJustificatifUrl,
    required String documentJustificatifNom,
  }) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/demandes-entreprise'),
      headers: ApiConfig.headers,
      body: json.encode({
        'nomEntreprise': nomEntreprise,
        'adresse': adresse,
        'telephone': telephone,
        'contactEmail': contactEmail,
        'responsableNom': responsableNom,
        'responsablePrenom': responsablePrenom,
        'responsableNumero': responsableNumero,
        'responsableEmail': responsableEmail,
        'documentJustificatifUrl': documentJustificatifUrl,
        'documentJustificatifNom': documentJustificatifNom,
      }),
    );
    return DemandeEntreprise.fromJson(_decodeBody(response));
  }

  /// Réservé à l'interface d'administration Super Admin.
  static Future<List<DemandeEntreprise>>
      fetchDemandesEntrepriseEnAttente() async {
    final response = await ApiClient.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/demandes-entreprise/en-attente'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => DemandeEntreprise.fromJson(e)).toList();
  }

  /// Réservé à l'interface d'administration Super Admin. Approuve la
  /// demande : le backend crée l'Entreprise + le compte ADMIN_ENTREPRISE,
  /// envoie les identifiants par e-mail, puis supprime la demande —
  /// renvoie donc l'Entreprise nouvellement créée, pas la demande.
  static Future<Entreprise> approuverDemandeEntreprise(
      String demandeId, String superAdminId) async {
    final response = await ApiClient.put(
      Uri.parse(
          '${ApiConfig.baseUrl}/admin/demandes-entreprise/$demandeId/approuver?superAdminId=$superAdminId'),
      headers: ApiConfig.headers,
    );
    return Entreprise.fromJson(_decodeBody(response));
  }

  /// Réservé à l'interface d'administration Super Admin.
  static Future<DemandeEntreprise> rejeterDemandeEntreprise(
      String demandeId, String superAdminId, String motif) async {
    final response = await ApiClient.put(
      Uri.parse(
          '${ApiConfig.baseUrl}/admin/demandes-entreprise/$demandeId/rejeter?superAdminId=$superAdminId'),
      headers: ApiConfig.headers,
      body: json.encode({'motif': motif}),
    );
    return DemandeEntreprise.fromJson(_decodeBody(response));
  }

  // ---------------- Utilisateurs ----------------

  /// Gestion des comptes (écran "Utilisateurs", Admin Entreprise / Super
  /// Admin uniquement — voir UtilisateurController#lister côté serveur,
  /// gardé par ENTREPRISE_UTILISATEURS_GERER / UTILISATEURS_GERER_GLOBAL).
  /// Pour un simple annuaire en lecture (afficher un nom sur une tâche,
  /// lister l'équipe d'un chantier), utiliser [fetchEquipe] à la place :
  /// cet appel-ci renvoie un 403 pour tout rôle qui n'administre pas les
  /// utilisateurs (Conducteur, Chef de chantier, Ingénieur, Client).
  static Future<List<Utilisateur>> fetchUtilisateurs() => _avecReplisCache(
        cle: 'utilisateurs',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/utilisateurs'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Utilisateur.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  /// Annuaire en lecture seule de l'entreprise (mêmes données que
  /// [fetchUtilisateurs], mais accessible à tout rôle disposant de
  /// Permission.equipeConsulter — voir UtilisateurController#listerEquipe
  /// côté serveur). Utilisé par le Planning (Gantt), l'onglet Équipe d'un
  /// chantier et l'écran Tâches pour résoudre le nom d'un responsable sans
  /// exposer les actions de gestion de compte (modifier/désactiver).
  static Future<List<Utilisateur>> fetchEquipe() => _avecReplisCache(
        cle: 'equipe',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/utilisateurs/equipe'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Utilisateur.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static Future<Utilisateur> fetchUtilisateurById(String id) async {
    final response = await ApiClient.get(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$id'),
      headers: ApiConfig.headers,
    );
    return UtilisateurDetail.fromJson(
            _decodeBody(response) as Map<String, dynamic>)
        .utilisateur;
  }

  /// Fiche détail d'un utilisateur (nom complet, email, téléphone, tâches
  /// et chantiers assignés) — écran Utilisateurs (Admin Entreprise) ou
  /// écran Profil (soi-même). Toujours recalculée côté serveur, donc jamais
  /// périmée contrairement à [utilisateurCourant] mis en cache à la
  /// connexion.
  static Future<UtilisateurDetail> fetchUtilisateurDetailById(String id) async {
    final response = await ApiClient.get(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$id'),
      headers: ApiConfig.headers,
    );
    return UtilisateurDetail.fromJson(
        _decodeBody(response) as Map<String, dynamic>);
  }

  /// Écran "Profil" : recharge la fiche de l'utilisateur connecté depuis le
  /// serveur (chantiers/tâches assignés à jour) et rafraîchit
  /// [utilisateurCourant] au passage. Repli sur cache hors ligne : le rôle
  /// et l'entreprise de l'utilisateur ne changent pas en cours de session,
  /// seuls les compteurs peuvent être légèrement périmés.
  static Future<UtilisateurDetail> fetchMonProfil() async {
    final detail = await _avecReplisCache(
      cle: 'mon_profil',
      requete: () => ApiClient.get(
        Uri.parse('${ApiConfig.baseUrl}/utilisateurs/moi'),
        headers: ApiConfig.headers,
      ),
      construire: (corps) =>
          UtilisateurDetail.fromJson(corps as Map<String, dynamic>),
    );
    utilisateurCourant = detail.utilisateur;
    return detail;
  }

  /// "Modifier mes informations" — écran Profil. Met à jour uniquement
  /// nom/prénom/email/téléphone (jamais le rôle ni l'entreprise, voir
  /// ModifierProfilRequest côté backend).
  static Future<Utilisateur> modifierMonProfil({
    required String nom,
    String prenom = '',
    required String email,
    String telephone = '',
  }) async {
    final response = await ApiClient.put(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/moi'),
      headers: ApiConfig.headers,
      body: json.encode({
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
      }),
    );
    final utilisateur = Utilisateur.fromJson(_decodeBody(response));
    utilisateurCourant = utilisateur;
    return utilisateur;
  }

  // ---------------- Chantiers ----------------

  static Future<List<Chantier>> fetchChantiers() => _avecReplisCache(
        cle: 'chantiers',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Chantier.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static Future<Chantier> fetchChantierById(String id) => _avecReplisCache(
        cle: 'chantier:$id',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$id'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => Chantier.fromJson(corps as Map<String, dynamic>),
      );

  /// Avancement réel/théorique, budget consommé, indicateur de santé et
  /// courbes en S — calculés côté serveur (règles §12.1-12.3), remplace les
  /// anciennes méthodes synchrones `courbePlanifiee`/`courbeReelle`.
  static Future<ChantierIndicateurs> fetchIndicateurs(String chantierId) =>
      _avecReplisCache(
        cle: 'indicateurs:$chantierId',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/indicateurs'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => ChantierIndicateurs.fromJson(corps),
      );

  /// Récupère les indicateurs de plusieurs chantiers en parallèle — utile
  /// pour les listes (accueil, dashboard) qui affichent un badge de santé
  /// et une barre d'avancement par chantier sans déclencher une requête
  /// séquentielle par carte. Hors ligne : un chantier dont les indicateurs
  /// n'ont encore jamais été mis en cache est simplement omis de la carte
  /// plutôt que de faire échouer tout l'écran (voir usages, tous
  /// null-safe via `indicateurs?.xxx`).
  static Future<Map<String, ChantierIndicateurs>> fetchIndicateursPourChantiers(
    List<Chantier> chantiers,
  ) async {
    final resultats = await Future.wait(chantiers.map((c) async {
      try {
        return await fetchIndicateurs(c.id);
      } catch (_) {
        return null;
      }
    }));
    return {
      for (final r in resultats)
        if (r != null) r.chantierId: r
    };
  }

  static Future<Chantier> creerChantier(Chantier chantier,
      {List<String>? equipeIds}) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/chantiers'),
      headers: ApiConfig.headers,
      body: json.encode(chantier.toRequestJson(equipeIds: equipeIds)),
    );
    return Chantier.fromJson(_decodeBody(response));
  }

  static Future<Chantier> mettreAJourChantier(
    String id,
    Chantier chantier, {
    List<String>? equipeIds,
  }) async {
    final response = await ApiClient.put(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$id'),
      headers: ApiConfig.headers,
      body: json.encode(chantier.toRequestJson(equipeIds: equipeIds)),
    );
    return Chantier.fromJson(_decodeBody(response));
  }

  // ---------------- Tâches ----------------

  static Future<List<Tache>> fetchTachesDuChantier(String chantierId) =>
      _avecReplisCache(
        cle: 'taches:$chantierId',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/taches'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Tache.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static Future<Tache> creerTache(Tache tache) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/taches'),
      headers: ApiConfig.headers,
      body: json.encode(tache.toRequestJson()),
    );
    return Tache.fromJson(_decodeBody(response));
  }

  static Future<Tache> mettreAJourTache(String id, Tache tache) async {
    final response = await ApiClient.put(
      Uri.parse('${ApiConfig.baseUrl}/taches/$id'),
      headers: ApiConfig.headers,
      body: json.encode(tache.toRequestJson()),
    );
    return Tache.fromJson(_decodeBody(response));
  }

  // ---------------- Rapports journaliers ----------------

  static Future<List<RapportJournalier>> fetchRapportsDuChantier(
      String chantierId) async {
    final distants = await _avecReplisCache(
      cle: 'rapports:$chantierId',
      requete: () => ApiClient.get(
        Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/rapports'),
        headers: ApiConfig.headers,
      ),
      construire: (corps) => (corps as List)
          .map((e) => RapportJournalier.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return _fusionnerCreationsLocales(
      distants: distants,
      dataType: QueueDataType.report,
      chantierId: chantierId,
      depuisDisplay: (m) => RapportJournalier.fromJson(m),
    );
  }

  /// `idClientSync` permet la déduplication côté serveur si ce rapport a
  /// déjà été envoyé par la file de synchronisation offline-first (§10.1).
  static Future<RapportJournalier> creerRapport(
    RapportJournalier rapport, {
    String? idClientSync,
  }) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/rapports'),
      headers: ApiConfig.headers,
      body: json.encode(rapport.toRequestJson(idClientSync: idClientSync)),
    );
    return RapportJournalier.fromJson(_decodeBody(response));
  }

  static Future<RapportJournalier> mettreAJourRapport(
      String id, RapportJournalier rapport) async {
    final response = await ApiClient.put(
      Uri.parse('${ApiConfig.baseUrl}/rapports/$id'),
      headers: ApiConfig.headers,
      body: json.encode(rapport.toRequestJson()),
    );
    return RapportJournalier.fromJson(_decodeBody(response));
  }

  static Future<RapportJournalier> validerRapport(
    String id,
    StatutValidationRapport statut,
  ) async {
    final response = await ApiClient.patch(
      Uri.parse('${ApiConfig.baseUrl}/rapports/$id/validation'),
      headers: ApiConfig.headers,
      body: json.encode({'statut': statut.name}),
    );
    return RapportJournalier.fromJson(_decodeBody(response));
  }

  // ---------------- Photos ----------------

  static Future<List<PhotoChantier>> fetchPhotosDuChantier(
      String chantierId) async {
    final distants = await _avecReplisCache(
      cle: 'photos:$chantierId',
      requete: () => ApiClient.get(
        Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/photos'),
        headers: ApiConfig.headers,
      ),
      construire: (corps) => (corps as List)
          .map((e) => PhotoChantier.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return _fusionnerCreationsLocales(
      distants: distants,
      dataType: QueueDataType.photo,
      chantierId: chantierId,
      depuisDisplay: (m) => PhotoChantier.fromJson(m),
    );
  }

  /// `idClientSync` permet la déduplication côté serveur si cette photo a
  /// déjà été envoyée par la file de synchronisation offline-first (§10.1).
  static Future<PhotoChantier> creerPhoto(
    PhotoChantier photo, {
    String? idClientSync,
  }) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/photos'),
      headers: ApiConfig.headers,
      body: json.encode(photo.toRequestJson(idClientSync: idClientSync)),
    );
    return PhotoChantier.fromJson(_decodeBody(response));
  }

  // ---------------- Dépenses ----------------

  static Future<List<Depense>> fetchDepensesDuChantier(String chantierId) =>
      _avecReplisCache(
        cle: 'depenses:$chantierId',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/depenses'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Depense.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  /// Répartition par catégorie — dépenses validées uniquement (§12.3),
  /// calculée côté serveur.
  static Future<Map<String, double>> fetchRepartitionParCategorie(
          String chantierId) =>
      _avecReplisCache(
        cle: 'repartition_depenses:$chantierId',
        requete: () => ApiClient.get(
          Uri.parse(
              '${ApiConfig.baseUrl}/chantiers/$chantierId/depenses/repartition'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, (value as num).toDouble())),
      );

  static Future<Depense> creerDepense(Depense depense) async {
    final response = await ApiClient.post(
      Uri.parse('${ApiConfig.baseUrl}/depenses'),
      headers: ApiConfig.headers,
      body: json.encode(depense.toRequestJson()),
    );
    return Depense.fromJson(_decodeBody(response));
  }

  // ---------------- Alertes ----------------

  static Future<List<Alerte>> fetchAlertesDuChantier(String chantierId) =>
      _avecReplisCache(
        cle: 'alertes_chantier:$chantierId',
        requete: () => ApiClient.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/alertes'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Alerte.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static Future<List<Alerte>> fetchAlertesUtilisateur(
    String utilisateurId, {
    bool nonLues = false,
  }) =>
      _avecReplisCache(
        cle: 'alertes_utilisateur:$utilisateurId:$nonLues',
        requete: () => ApiClient.get(
          Uri.parse(
              '${ApiConfig.baseUrl}/utilisateurs/$utilisateurId/alertes?nonLues=$nonLues'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as List)
            .map((e) => Alerte.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static Future<Alerte> marquerAlerteLue(String id) async {
    final response = await ApiClient.patch(
      Uri.parse('${ApiConfig.baseUrl}/alertes/$id/lue'),
      headers: ApiConfig.headers,
    );
    return Alerte.fromJson(_decodeBody(response));
  }
}
