enum RoleUtilisateur { chefChantier, conducteur, direction, client }

extension RoleUtilisateurX on RoleUtilisateur {
  String get label {
    switch (this) {
      case RoleUtilisateur.chefChantier:
        return 'Chef de chantier';
      case RoleUtilisateur.conducteur:
        return 'Conducteur de travaux';
      case RoleUtilisateur.direction:
        return 'Direction';
      case RoleUtilisateur.client:
        return 'Client';
    }
  }
}

/// Entité Utilisateur — champs alignés sur le modèle de données (§9.1).
/// Le rôle est modélisé ici comme une énumération fixe (4 valeurs) côté
/// mobile ; côté Spring Boot il correspond à l'entité Rôle {id, nom}
/// référencée par une clé étrangère, pour rester extensible côté serveur.
class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final RoleUtilisateur role;
  final List<String> chantiersAssignes;
  final String initiales;
  final String email;
  final String telephone;
  final bool actif;
  final DateTime dateCreation;

  const Utilisateur({
    required this.id,
    required this.nom,
    this.prenom = '',
    required this.role,
    required this.chantiersAssignes,
    required this.initiales,
    this.email = '',
    this.telephone = '',
    this.actif = true,
    required this.dateCreation,
  });

  String get nomComplet => prenom.isEmpty ? nom : '$prenom $nom';
}
