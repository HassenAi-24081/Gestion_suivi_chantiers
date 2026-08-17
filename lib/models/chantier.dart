import '../theme/app_theme.dart';

/// Entité Chantier — champs alignés sur le modèle de données (section 9.1).
/// L'avancement réel/théorique et le budget réalisé ne sont PAS stockés ici :
/// ce sont des agrégats calculés à partir des Tâches et Dépenses rattachées
/// (voir lib/logic/regles_metier.dart), comme le prévoit le modèle relationnel.
class Chantier {
  final String id;
  final String nom;
  final String description;
  final String adresse;
  final double latitude;
  final double longitude;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double budget;
  final ChantierStatut statut;

  /// Seuil de dépassement budgétaire (fraction du budget, ex. 0.80 = 80%),
  /// configurable par chantier — règle de gestion §12.3.
  final double seuilAlerteBudget;

  /// Tolérance de retard en points de pourcentage avant déclenchement d'une
  /// alerte — règle de gestion §12.2 (évite les fausses alertes).
  final double toleranceRetard;

  /// Conducteur de travaux responsable du chantier — champ obligatoire à
  /// la création (voir écran CreerChantierScreen), miroir de
  /// Chantier#conducteur côté backend. Détermine notamment les chantiers
  /// visibles par un utilisateur de rôle conducteur (filtrage appliqué
  /// côté serveur, voir ChantierService#listerTous).
  final String conducteurId;
  final String? conducteurNom;

  const Chantier({
    required this.id,
    required this.nom,
    required this.description,
    required this.adresse,
    required this.latitude,
    required this.longitude,
    required this.dateDebut,
    required this.dateFin,
    required this.budget,
    required this.statut,
    this.seuilAlerteBudget = 0.80,
    this.toleranceRetard = 5,
    this.conducteurId = '',
    this.conducteurNom,
  });

  factory Chantier.fromJson(Map<String, dynamic> json) {
    return Chantier(
      id: json['id'] as String,
      nom: json['nom'] as String,
      description: json['description'] as String? ?? '',
      adresse: json['adresse'] as String,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      dateDebut: DateTime.parse(json['dateDebut'] as String),
      dateFin: DateTime.parse(json['dateFin'] as String),
      budget: (json['budget'] as num).toDouble(),
      statut: ChantierStatut.values.byName(json['statut'] as String),
      seuilAlerteBudget: (json['seuilAlerteBudget'] as num?)?.toDouble() ?? 0.80,
      toleranceRetard: (json['toleranceRetard'] as num?)?.toDouble() ?? 5,
      conducteurId: json['conducteurId'] as String? ?? '',
      conducteurNom: json['conducteurNom'] as String?,
    );
  }

  Map<String, dynamic> toRequestJson({List<String>? equipeIds}) => {
        'nom': nom,
        'description': description,
        'adresse': adresse,
        'latitude': latitude,
        'longitude': longitude,
        'dateDebut': dateDebut.toIso8601String().split('T').first,
        'dateFin': dateFin.toIso8601String().split('T').first,
        'budget': budget,
        'statut': statut.name,
        'seuilAlerteBudget': seuilAlerteBudget,
        'toleranceRetard': toleranceRetard,
        'conducteurId': conducteurId,
        if (equipeIds != null) 'equipeIds': equipeIds,
      };
}
