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
  });
}
