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

  // ---------------- Authentification ----------------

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

  /// Inscription publique d'une entreprise (document déjà téléversé sur
  /// Firebase Storage — voir StorageService). Démarre au statut EN_ATTENTE.
  static Future<Entreprise> creerEntreprise({
    required String nom,
    String adresse = '',
    String telephone = '',
    String email = '',
    required String documentJustificatifUrl,
    required String documentJustificatifNom,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/entreprises'),
      headers: ApiConfig.headers,
      body: json.encode({
        'nom': nom,
        'adresse': adresse,
        'telephone': telephone,
        'email': email,
        'documentJustificatifUrl': documentJustificatifUrl,
        'documentJustificatifNom': documentJustificatifNom,
      }),
    );
    return Entreprise.fromJson(_decodeBody(response));
  }

  /// Réservé à l'interface d'administration Super Admin.
  static Future<List<Entreprise>> fetchEntreprisesEnAttente() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/entreprises/en-attente'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Entreprise.fromJson(e)).toList();
  }

  /// Réservé à l'interface d'administration Super Admin.
  static Future<Entreprise> validerEntreprise(
      String entrepriseId, String superAdminId) async {
    final response = await http.put(
      Uri.parse(
          '${ApiConfig.baseUrl}/admin/entreprises/$entrepriseId/valider?superAdminId=$superAdminId'),
      headers: ApiConfig.headers,
    );
    return Entreprise.fromJson(_decodeBody(response));
  }

  /// Réservé à l'interface d'administration Super Admin.
  static Future<Entreprise> rejeterEntreprise(
      String entrepriseId, String superAdminId, String motif) async {
    final response = await http.put(
      Uri.parse(
          '${ApiConfig.baseUrl}/admin/entreprises/$entrepriseId/rejeter?superAdminId=$superAdminId'),
      headers: ApiConfig.headers,
      body: json.encode({'motif': motif}),
    );
    return Entreprise.fromJson(_decodeBody(response));
  }

  // ---------------- Demandes de création d'entreprise ----------------
  //
  // Nouveau flux d'inscription en deux temps : dépôt public d'une demande
  // (aucune Entreprise/Utilisateur n'existe encore), puis approbation ou
  // rejet par un Super Admin (voir AdminEntrepriseQueueScreen). À
  // l'approbation, le backend crée l'Entreprise et le compte
  // ADMIN_ENTREPRISE, envoie les identifiants temporaires par e-mail au
  // responsable, et supprime la demande — voir DemandeEntrepriseService
  // côté backend. Remplace l'ancien `creerEntreprise` ci-dessus comme
  // point d'entrée d'inscription.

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

  static Future<List<Utilisateur>> fetchUtilisateurs() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Utilisateur.fromJson(e)).toList();
  }

  static Future<Utilisateur> fetchUtilisateurById(String id) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/utilisateurs/$id'),
      headers: ApiConfig.headers,
    );
    return Utilisateur.fromJson(_decodeBody(response));
  }

  // ---------------- Chantiers ----------------

  static Future<List<Chantier>> fetchChantiers() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Chantier.fromJson(e)).toList();
  }

  static Future<Chantier> fetchChantierById(String id) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$id'),
      headers: ApiConfig.headers,
    );
    return Chantier.fromJson(_decodeBody(response));
  }

  /// Avancement réel/théorique, budget consommé, indicateur de santé et
  /// courbes en S — calculés côté serveur (règles §12.1-12.3), remplace les
  /// anciennes méthodes synchrones `courbePlanifiee`/`courbeReelle`.
  static Future<ChantierIndicateurs> fetchIndicateurs(String chantierId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/indicateurs'),
      headers: ApiConfig.headers,
    );
    return ChantierIndicateurs.fromJson(_decodeBody(response));
  }

  /// Récupère les indicateurs de plusieurs chantiers en parallèle — utile
  /// pour les listes (accueil, dashboard) qui affichent un badge de santé
  /// et une barre d'avancement par chantier sans déclencher une requête
  /// séquentielle par carte.
  static Future<Map<String, ChantierIndicateurs>> fetchIndicateursPourChantiers(
    List<Chantier> chantiers,
  ) async {
    final resultats =
        await Future.wait(chantiers.map((c) => fetchIndicateurs(c.id)));
    return {for (final r in resultats) r.chantierId: r};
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

  static Future<List<Tache>> fetchTachesDuChantier(String chantierId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/taches'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Tache.fromJson(e)).toList();
  }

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

  static Future<List<RapportJournalier>> fetchRapportsDuChantier(
      String chantierId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/rapports'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => RapportJournalier.fromJson(e)).toList();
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

  static Future<List<PhotoChantier>> fetchPhotosDuChantier(
      String chantierId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/photos'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => PhotoChantier.fromJson(e)).toList();
  }

  static Future<PhotoChantier> creerPhoto(PhotoChantier photo) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/photos'),
      headers: ApiConfig.headers,
      body: json.encode(photo.toRequestJson()),
    );
    return PhotoChantier.fromJson(_decodeBody(response));
  }

  // ---------------- Dépenses ----------------

  static Future<List<Depense>> fetchDepensesDuChantier(
      String chantierId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/depenses'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Depense.fromJson(e)).toList();
  }

  /// Répartition par catégorie — dépenses validées uniquement (§12.3),
  /// calculée côté serveur.
  static Future<Map<String, double>> fetchRepartitionParCategorie(
      String chantierId) async {
    final response = await http.get(
      Uri.parse(
          '${ApiConfig.baseUrl}/chantiers/$chantierId/depenses/repartition'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as Map<String, dynamic>;
    return body.map((key, value) => MapEntry(key, (value as num).toDouble()));
  }

  static Future<Depense> creerDepense(Depense depense) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/depenses'),
      headers: ApiConfig.headers,
      body: json.encode(depense.toRequestJson()),
    );
    return Depense.fromJson(_decodeBody(response));
  }

  // ---------------- Alertes ----------------

  static Future<List<Alerte>> fetchAlertesDuChantier(String chantierId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/chantiers/$chantierId/alertes'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Alerte.fromJson(e)).toList();
  }

  static Future<List<Alerte>> fetchAlertesUtilisateur(
    String utilisateurId, {
    bool nonLues = false,
  }) async {
    final response = await http.get(
      Uri.parse(
          '${ApiConfig.baseUrl}/utilisateurs/$utilisateurId/alertes?nonLues=$nonLues'),
      headers: ApiConfig.headers,
    );
    final body = _decodeBody(response) as List<dynamic>;
    return body.map((e) => Alerte.fromJson(e)).toList();
  }

  static Future<Alerte> marquerAlerteLue(String id) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/alertes/$id/lue'),
      headers: ApiConfig.headers,
    );
    return Alerte.fromJson(_decodeBody(response));
  }
}
