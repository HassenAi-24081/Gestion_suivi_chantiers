enum TacheStatut { aFaire, enCours, terminee }

extension TacheStatutX on TacheStatut {
  String get label {
    switch (this) {
      case TacheStatut.aFaire:
        return 'À faire';
      case TacheStatut.enCours:
        return 'En cours';
      case TacheStatut.terminee:
        return 'Terminée';
    }
  }
}

enum TachePriorite { basse, normale, haute, critique }

extension TachePrioriteX on TachePriorite {
  String get label {
    switch (this) {
      case TachePriorite.basse:
        return 'Basse';
      case TachePriorite.normale:
        return 'Normale';
      case TachePriorite.haute:
        return 'Haute';
      case TachePriorite.critique:
        return 'Critique';
    }
  }
}

/// Entité Tâche — champs alignés sur le modèle de données (section 9.1).
/// L'avancement théorique n'est pas stocké : il est calculé au prorata du
/// temps écoulé (règle de gestion §12.1) via lib/logic/regles_metier.dart.
class Tache {
  final String id;
  final String chantierId;
  final String titre;
  final String description;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double avancement; // 0-100, saisi manuellement par le chef de chantier
  final TacheStatut statut;
  final TachePriorite priorite;
  final String responsableId; // référence Utilisateur.id
  final List<String> dependances; // ids d'autres tâches (jalons/dépendances)

  const Tache({
    required this.id,
    required this.chantierId,
    required this.titre,
    this.description = '',
    required this.dateDebut,
    required this.dateFin,
    required this.avancement,
    this.statut = TacheStatut.enCours,
    this.priorite = TachePriorite.normale,
    required this.responsableId,
    this.dependances = const [],
  });

  factory Tache.fromJson(Map<String, dynamic> json) {
    return Tache(
      id: json['id'] as String,
      chantierId: json['chantierId'] as String,
      titre: json['titre'] as String,
      description: json['description'] as String? ?? '',
      dateDebut: DateTime.parse(json['dateDebut'] as String),
      dateFin: DateTime.parse(json['dateFin'] as String),
      avancement: (json['avancement'] as num).toDouble(),
      statut: TacheStatut.values.byName(json['statut'] as String),
      priorite: TachePriorite.values.byName(json['priorite'] as String),
      responsableId: json['responsableId'] as String? ?? '',
      dependances: List<String>.from(json['dependances'] ?? []),
    );
  }

  Map<String, dynamic> toRequestJson() => {
        'chantierId': chantierId,
        'titre': titre,
        'description': description,
        'dateDebut': dateDebut.toIso8601String().split('T').first,
        'dateFin': dateFin.toIso8601String().split('T').first,
        'avancement': avancement,
        'statut': statut.name,
        'priorite': priorite.name,
        // Le backend (TacheRequest.responsableId) est optionnel et attend
        // `null` en son absence — jamais une chaîne vide, qui ferait
        // échouer la conversion `Long.valueOf("")` côté serveur (erreur
        // 500). Voir TacheService#appliquerRequest.
        'responsableId': responsableId.isEmpty ? null : responsableId,
        'dependances': dependances,
      };

  /// Représentation complète (symétrique de [fromJson]) — utilisée pour
  /// stocker une copie de cette tâche dans la file de synchronisation
  /// hors ligne (§10.2) afin de rejouer la mise à jour d'avancement une
  /// fois le réseau revenu.
  Map<String, dynamic> toJson() => {
        'id': id,
        'chantierId': chantierId,
        'titre': titre,
        'description': description,
        'dateDebut': dateDebut.toIso8601String(),
        'dateFin': dateFin.toIso8601String(),
        'avancement': avancement,
        'statut': statut.name,
        'priorite': priorite.name,
        'responsableId': responsableId,
        'dependances': dependances,
      };
}
