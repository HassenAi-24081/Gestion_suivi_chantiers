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

  factory RapportJournalier.fromJson(Map<String, dynamic> json) {
    return RapportJournalier(
      id: json['id'] as String,
      chantierId: json['chantierId'] as String,
      utilisateurId: json['utilisateurId'] as String,
      date: DateTime.parse(json['date'] as String),
      meteo: json['meteo'] as String? ?? '',
      effectif: (json['effectif'] as num?)?.toInt() ?? 0,
      incidents: json['incidents'] as String? ?? '',
      observations: json['observations'] as String? ?? '',
      signe: json['signe'] as bool? ?? false,
      statutSync: SyncStatus.values.byName(json['statutSync'] as String),
      statutValidation:
          StatutValidationRapport.values.byName(json['statutValidation'] as String),
      avancementDuJour: (json['avancementDuJour'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toRequestJson({String? idClientSync}) => {
        'chantierId': chantierId,
        'utilisateurId': utilisateurId,
        'date': date.toIso8601String().split('T').first,
        'meteo': meteo,
        'effectif': effectif,
        'incidents': incidents,
        'observations': observations,
        'signe': signe,
        'avancementDuJour': avancementDuJour,
        if (idClientSync != null) 'idClientSync': idClientSync,
      };

  /// Représentation complète (symétrique de [fromJson]) — utilisée pour
  /// stocker une copie affichable de ce rapport dans la file de
  /// synchronisation hors ligne (§10.2), afin qu'il apparaisse dans les
  /// listes avant même d'avoir été confirmé par le serveur.
  Map<String, dynamic> toJson() => {
        'id': id,
        'chantierId': chantierId,
        'utilisateurId': utilisateurId,
        'date': date.toIso8601String(),
        'meteo': meteo,
        'effectif': effectif,
        'incidents': incidents,
        'observations': observations,
        'signe': signe,
        'statutSync': statutSync.name,
        'statutValidation': statutValidation.name,
        'avancementDuJour': avancementDuJour,
      };

  RapportJournalier copyWith({String? id, SyncStatus? statutSync}) => RapportJournalier(
        id: id ?? this.id,
        chantierId: chantierId,
        utilisateurId: utilisateurId,
        date: date,
        meteo: meteo,
        effectif: effectif,
        incidents: incidents,
        observations: observations,
        signe: signe,
        statutSync: statutSync ?? this.statutSync,
        statutValidation: statutValidation,
        avancementDuJour: avancementDuJour,
      );
}
