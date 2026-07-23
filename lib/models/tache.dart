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
}
