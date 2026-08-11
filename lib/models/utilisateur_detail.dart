import '../theme/app_theme.dart';
import 'tache.dart';
import 'utilisateur.dart';

/// Miroir de TacheResumeDto côté Spring Boot (dto/TacheResumeDto.java) —
/// résumé léger d'une tâche assignée, affiché dans la fiche détail d'un
/// utilisateur.
class TacheResume {
  final String id;
  final String titre;
  final TacheStatut statut;
  final String chantierId;
  final String chantierNom;

  const TacheResume({
    required this.id,
    required this.titre,
    required this.statut,
    required this.chantierId,
    required this.chantierNom,
  });

  factory TacheResume.fromJson(Map<String, dynamic> json) {
    return TacheResume(
      id: json['id'] as String,
      titre: json['titre'] as String,
      statut: TacheStatut.values.byName(json['statut'] as String),
      chantierId: json['chantierId'] as String,
      chantierNom: json['chantierNom'] as String,
    );
  }
}

/// Miroir de ChantierResumeDto côté Spring Boot (dto/ChantierResumeDto.java)
/// — résumé léger d'un chantier auquel un utilisateur est affecté.
class ChantierResume {
  final String id;
  final String nom;
  final ChantierStatut statut;

  const ChantierResume({
    required this.id,
    required this.nom,
    required this.statut,
  });

  factory ChantierResume.fromJson(Map<String, dynamic> json) {
    return ChantierResume(
      id: json['id'] as String,
      nom: json['nom'] as String,
      statut: ChantierStatut.values.byName(json['statut'] as String),
    );
  }
}

/// Miroir de UtilisateurDetailDto côté Spring Boot
/// (dto/UtilisateurDetailDto.java) — fiche détail d'un utilisateur,
/// renvoyée par `GET /api/utilisateurs/{id}` et `GET /api/utilisateurs/moi`.
/// Contrairement à [Utilisateur] (issu de la connexion/inscription ou des
/// listes), cette fiche est toujours fraîchement recalculée côté serveur :
/// c'est la source de vérité pour les chantiers/tâches réellement assignés
/// au moment de la consultation (l'objet [Utilisateur] mis en cache après
/// la connexion peut devenir périmé si un administrateur modifie les
/// affectations entre-temps).
class UtilisateurDetail {
  final Utilisateur utilisateur;
  final List<TacheResume> tachesAssignees;
  final List<ChantierResume> chantiersAssignes;

  const UtilisateurDetail({
    required this.utilisateur,
    required this.tachesAssignees,
    required this.chantiersAssignes,
  });

  factory UtilisateurDetail.fromJson(Map<String, dynamic> json) {
    return UtilisateurDetail(
      utilisateur: Utilisateur.fromJson(json['utilisateur'] as Map<String, dynamic>),
      tachesAssignees: (json['tachesAssignees'] as List<dynamic>? ?? [])
          .map((e) => TacheResume.fromJson(e as Map<String, dynamic>))
          .toList(),
      chantiersAssignes: (json['chantiersAssignes'] as List<dynamic>? ?? [])
          .map((e) => ChantierResume.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
