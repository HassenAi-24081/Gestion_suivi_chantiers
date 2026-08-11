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

/// Configuration et bas niveau HTTP partagés par tous les appels API.
///
/// `baseUrl` cible l'émulateur Android (`10.0.2.2` redirige vers `localhost`
/// de la machine hôte, où tourne le backend Spring Boot sur le port 8081 —
/// voir api/backend/src/main/resources/application.properties). Sur un
/// appareil physique ou iOS, remplacer par l'adresse IP réelle du serveur.
///
/// L'API est protégée par jeton JWT (§16.1) : chaque requête (hors
/// /auth/login et /auth/register) doit porter l'en-tête
/// `Authorization: Bearer <token>` — voir [ApiService.token] et [headers].
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://192.168.100.5:8081/api';

  /// Jeton JWT courant, renseigné après [ApiService.login]/[ApiService.register].
  static String? token;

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

/// Client API du backend Spring Boot (`api/backend/`). Remplace l'ancienne
/// classe `MockData` : chaque ancienne propriété statique en mémoire
/// (`chantiers`, `taches`, ...) devient une méthode `Future<...>` qui
/// interroge le serveur. Voir api/backend/README.md pour le détail des
/// endpoints et du contrat JSON.
class ApiService {
  ApiService._();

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
      unawaited(LocalDb.instance.cacheSet(cle, json.encode(corps)).catchError((_) {}));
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
        .where((it) => it.action == QueueAction.create && it.displayJson != null)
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
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/login'),
      headers: ApiConfig.headers,
      body: json.encode({'email': email, 'motDePasse': motDePasse}),
    );
    final body = _decodeBody(response) as Map<String, dynamic>;
    ApiConfig.token = body['token'] as String?;
    utilisateurCourant = Utilisateur.fromJson(body['utilisateur']);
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
    ApiConfig.token = body['token'] as String?;
    utilisateurCourant = Utilisateur.fromJson(body['utilisateur']);
    return utilisateurCourant!;
  }

  static void deconnecter() {
    utilisateurCourant = null;
    ApiConfig.token = null;
  }

  /// Étape 1 de l'écran « Mot de passe oublié » : demande l'envoi d'un
  /// code à 6 chiffres à `email`. Répond toujours avec succès côté
  /// serveur, que l'email corresponde ou non à un compte (voir
  /// AuthController#motDePasseOublie), donc cette méthode ne renvoie rien
  /// à interpréter : afficher un message de confirmation générique.
  static Future<void> demanderReinitialisationMotDePasse(String email) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/mot-de-passe-oublie'),
      headers: ApiConfig.headers,
      body: json.encode({'email': email}),
    );
    _decodeBody(response);
  }

  /// Étape 2 : code reçu + nouveau mot de passe.
  static Future<void> reinitialiserMotDePasse({
    required String email,
    required String code,
    required String nouveauMotDePasse,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/reinitialiser-mot-de-passe'),
      headers: ApiConfig.headers,
      body: json.encode({
        'email': email,
        'code': code,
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
    final response = await http.get(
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
    final response = await http.post(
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
  static Future<List<DemandeEntreprise>> fetchDemandesEntrepriseEnAttente() async {
    final response = await http.get(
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
    final response = await http.put(
      Uri.parse(
          '${ApiConfig.baseUrl}/admin/demandes-entreprise/$demandeId/approuver?superAdminId=$superAdminId'),
      headers: ApiConfig.headers,
    );
    return Entreprise.fromJson(_decodeBody(response));
  }

  /// Réservé à l'interface d'administration Super Admin.
  static Future<DemandeEntreprise> rejeterDemandeEntreprise(
      String demandeId, String superAdminId, String motif) async {
    final response = await http.put(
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
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/utilisateurs'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Utilisateur.fromJson(e as Map<String, dynamic>)).toList(),
      );

  /// Annuaire en lecture seule de l'entreprise (mêmes données que
  /// [fetchUtilisateurs], mais accessible à tout rôle disposant de
  /// Permission.equipeConsulter — voir UtilisateurController#listerEquipe
  /// côté serveur). Utilisé par le Planning (Gantt), l'onglet Équipe d'un
  /// chantier et l'écran Tâches pour résoudre le nom d'un responsable sans
  /// exposer les actions de gestion de compte (modifier/désactiver).
  static Future<List<Utilisateur>> fetchEquipe() => _avecReplisCache(
        cle: 'equipe',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/utilisateurs/equipe'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Utilisateur.fromJson(e as Map<String, dynamic>)).toList(),
      );

  static Future<Utilisateur> fetchUtilisateurById(String id) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$id'),
      headers: ApiConfig.headers,
    );
    return UtilisateurDetail.fromJson(_decodeBody(response) as Map<String, dynamic>).utilisateur;
  }

  /// Fiche détail d'un utilisateur (nom complet, email, téléphone, tâches
  /// et chantiers assignés) — écran Utilisateurs (Admin Entreprise) ou
  /// écran Profil (soi-même). Toujours recalculée côté serveur, donc jamais
  /// périmée contrairement à [utilisateurCourant] mis en cache à la
  /// connexion.
  static Future<UtilisateurDetail> fetchUtilisateurDetailById(String id) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$id'),
      headers: ApiConfig.headers,
    );
    return UtilisateurDetail.fromJson(_decodeBody(response) as Map<String, dynamic>);
  }

  /// Écran "Profil" : recharge la fiche de l'utilisateur connecté depuis le
  /// serveur (chantiers/tâches assignés à jour) et rafraîchit
  /// [utilisateurCourant] au passage. Repli sur cache hors ligne : le rôle
  /// et l'entreprise de l'utilisateur ne changent pas en cours de session,
  /// seuls les compteurs peuvent être légèrement périmés.
  static Future<UtilisateurDetail> fetchMonProfil() async {
    final detail = await _avecReplisCache(
      cle: 'mon_profil',
      requete: () => http.get(
        Uri.parse('${ApiConfig.baseUrl}/utilisateurs/moi'),
        headers: ApiConfig.headers,
      ),
      construire: (corps) => UtilisateurDetail.fromJson(corps as Map<String, dynamic>),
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
    final response = await http.put(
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
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Chantier.fromJson(e as Map<String, dynamic>)).toList(),
      );

  static Future<Chantier> fetchChantierById(String id) => _avecReplisCache(
        cle: 'chantier:$id',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$id'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => Chantier.fromJson(corps as Map<String, dynamic>),
      );

  /// Avancement réel/théorique, budget consommé, indicateur de santé et
  /// courbes en S — calculés côté serveur (règles §12.1-12.3), remplace les
  /// anciennes méthodes synchrones `courbePlanifiee`/`courbeReelle`.
  static Future<ChantierIndicateurs> fetchIndicateurs(String chantierId) => _avecReplisCache(
        cle: 'indicateurs:$chantierId',
        requete: () => http.get(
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
    return {for (final r in resultats) if (r != null) r.chantierId: r};
  }

  static Future<Chantier> creerChantier(Chantier chantier,
      {List<String>? equipeIds}) async {
    final response = await http.post(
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
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$id'),
      headers: ApiConfig.headers,
      body: json.encode(chantier.toRequestJson(equipeIds: equipeIds)),
    );
    return Chantier.fromJson(_decodeBody(response));
  }

  // ---------------- Tâches ----------------

  static Future<List<Tache>> fetchTachesDuChantier(String chantierId) => _avecReplisCache(
        cle: 'taches:$chantierId',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/taches'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Tache.fromJson(e as Map<String, dynamic>)).toList(),
      );

  static Future<Tache> creerTache(Tache tache) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/taches'),
      headers: ApiConfig.headers,
      body: json.encode(tache.toRequestJson()),
    );
    return Tache.fromJson(_decodeBody(response));
  }

  static Future<Tache> mettreAJourTache(String id, Tache tache) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/taches/$id'),
      headers: ApiConfig.headers,
      body: json.encode(tache.toRequestJson()),
    );
    return Tache.fromJson(_decodeBody(response));
  }

  // ---------------- Rapports journaliers ----------------

  static Future<List<RapportJournalier>> fetchRapportsDuChantier(String chantierId) async {
    final distants = await _avecReplisCache(
      cle: 'rapports:$chantierId',
      requete: () => http.get(
        Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/rapports'),
        headers: ApiConfig.headers,
      ),
      construire: (corps) =>
          (corps as List).map((e) => RapportJournalier.fromJson(e as Map<String, dynamic>)).toList(),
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
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/rapports'),
      headers: ApiConfig.headers,
      body: json.encode(rapport.toRequestJson(idClientSync: idClientSync)),
    );
    return RapportJournalier.fromJson(_decodeBody(response));
  }

  static Future<RapportJournalier> mettreAJourRapport(
      String id, RapportJournalier rapport) async {
    final response = await http.put(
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
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/rapports/$id/validation'),
      headers: ApiConfig.headers,
      body: json.encode({'statut': statut.name}),
    );
    return RapportJournalier.fromJson(_decodeBody(response));
  }

  // ---------------- Photos ----------------

  static Future<List<PhotoChantier>> fetchPhotosDuChantier(String chantierId) async {
    final distants = await _avecReplisCache(
      cle: 'photos:$chantierId',
      requete: () => http.get(
        Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/photos'),
        headers: ApiConfig.headers,
      ),
      construire: (corps) =>
          (corps as List).map((e) => PhotoChantier.fromJson(e as Map<String, dynamic>)).toList(),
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
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/photos'),
      headers: ApiConfig.headers,
      body: json.encode(photo.toRequestJson(idClientSync: idClientSync)),
    );
    return PhotoChantier.fromJson(_decodeBody(response));
  }

  // ---------------- Dépenses ----------------

  static Future<List<Depense>> fetchDepensesDuChantier(String chantierId) => _avecReplisCache(
        cle: 'depenses:$chantierId',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/depenses'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Depense.fromJson(e as Map<String, dynamic>)).toList(),
      );

  /// Répartition par catégorie — dépenses validées uniquement (§12.3),
  /// calculée côté serveur.
  static Future<Map<String, double>> fetchRepartitionParCategorie(String chantierId) =>
      _avecReplisCache(
        cle: 'repartition_depenses:$chantierId',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/depenses/repartition'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) => (corps as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, (value as num).toDouble())),
      );

  static Future<Depense> creerDepense(Depense depense) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/depenses'),
      headers: ApiConfig.headers,
      body: json.encode(depense.toRequestJson()),
    );
    return Depense.fromJson(_decodeBody(response));
  }

  // ---------------- Alertes ----------------

  static Future<List<Alerte>> fetchAlertesDuChantier(String chantierId) => _avecReplisCache(
        cle: 'alertes_chantier:$chantierId',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/alertes'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Alerte.fromJson(e as Map<String, dynamic>)).toList(),
      );

  static Future<List<Alerte>> fetchAlertesUtilisateur(
    String utilisateurId, {
    bool nonLues = false,
  }) =>
      _avecReplisCache(
        cle: 'alertes_utilisateur:$utilisateurId:$nonLues',
        requete: () => http.get(
          Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$utilisateurId/alertes?nonLues=$nonLues'),
          headers: ApiConfig.headers,
        ),
        construire: (corps) =>
            (corps as List).map((e) => Alerte.fromJson(e as Map<String, dynamic>)).toList(),
      );

  static Future<Alerte> marquerAlerteLue(String id) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/alertes/$id/lue'),
      headers: ApiConfig.headers,
    );
    return Alerte.fromJson(_decodeBody(response));
  }
}
