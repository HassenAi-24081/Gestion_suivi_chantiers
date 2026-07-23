import '../theme/app_theme.dart';

/// Statut de validation du rapport — distinct du statut de synchronisation.
/// Un rapport signé ne peut plus être modifié ; sa validation par le
/// conducteur change ce statut sans jamais altérer le contenu initial
/// (règle de gestion §12.5).
enum StatutValidationRapport { brouillon, enAttenteValidation, valide, rejete }

extension StatutValidationRapportX on StatutValidationRapport {
  String get label {
    switch (this) {
      case StatutValidationRapport.brouillon:
        return 'Brouillon';
      case StatutValidationRapport.enAttenteValidation:
        return 'En attente de validation';
      case StatutValidationRapport.valide:
        return 'Validé';
      case StatutValidationRapport.rejete:
        return 'Complément demandé';
    }
  }
}

/// Entité Rapport journalier — champs alignés sur le modèle de données (§9.1).
class RapportJournalier {
  final String id;
  final String chantierId;
  final String utilisateurId; // auteur (chef de chantier)
  final DateTime date;
  final String meteo;
  final int effectif;
  final String incidents;
  final String observations;
  final bool signe;
  final SyncStatus statutSync;
  final StatutValidationRapport statutValidation;
  final double avancementDuJour;

  const RapportJournalier({
    required this.id,
    required this.chantierId,
    required this.utilisateurId,
    required this.date,
    required this.meteo,
    required this.effectif,
    required this.incidents,
    this.observations = '',
    required this.signe,
    required this.statutSync,
    this.statutValidation = StatutValidationRapport.brouillon,
    required this.avancementDuJour,
  });
}
