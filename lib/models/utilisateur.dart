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

  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      id: json['id'] as String,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String? ?? '',
      role: RoleUtilisateur.values.byName(json['role'] as String),
      chantiersAssignes: List<String>.from(json['chantiersAssignes'] ?? []),
      initiales: json['initiales'] as String,
      email: json['email'] as String? ?? '',
      telephone: json['telephone'] as String? ?? '',
      actif: json['actif'] as bool? ?? true,
      dateCreation: DateTime.parse(json['dateCreation'] as String),
    );
  }

  Map<String, dynamic> toRequestJson() => {
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
        'role': role.name,
        'actif': actif,
      };

  String get nomComplet => prenom.isEmpty ? nom : '$prenom $nom';
}
