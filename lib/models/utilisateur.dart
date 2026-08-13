/// Miroir de RoleType côté Spring Boot (model/enums/RoleType.java).
///
/// superAdmin est inclus ici pour permettre la désérialisation correcte
/// d'un Utilisateur renvoyé par l'API (ex. listes côté admin web), mais ne
/// doit JAMAIS être proposé comme choix dans l'app mobile : sa création
/// est réservée à l'interface d'administration web dédiée (voir
/// écran d'ajout d'utilisateur — AddUserScreen exclut volontairement
/// cette valeur de son sélecteur de rôle).
enum RoleUtilisateur {
  superAdmin,
  adminEntreprise,
  chefChantier,
  conducteur,
  ingenieur,
  client
}

extension RoleUtilisateurX on RoleUtilisateur {
  String get label {
    switch (this) {
      case RoleUtilisateur.superAdmin:
        return 'Super Admin';
      case RoleUtilisateur.adminEntreprise:
        return 'Admin Entreprise';
      case RoleUtilisateur.chefChantier:
        return 'Chef de chantier';
      case RoleUtilisateur.conducteur:
        return 'Conducteur de travaux';
      case RoleUtilisateur.ingenieur:
        return 'Ingénieur';
      case RoleUtilisateur.client:
        return 'Client';
    }
  }
}

/// Entité Utilisateur — champs alignés sur le modèle de données (§9.1).
/// Le rôle est modélisé ici comme une énumération fixe côté mobile ;
/// côté Spring Boot il correspond à l'entité Rôle {id, nom} référencée par
/// une clé étrangère, pour rester extensible côté serveur.
class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final RoleUtilisateur role;

  /// Entreprise de rattachement (null uniquement pour un Super Admin).
  final String? entrepriseId;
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
    this.entrepriseId,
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
      entrepriseId: json['entrepriseId'] as String?,
      chantiersAssignes: List<String>.from(json['chantiersAssignes'] ?? []),
      initiales: json['initiales'] as String,
      email: json['email'] as String? ?? '',
      telephone: json['telephone'] as String? ?? '',
      actif: json['actif'] as bool? ?? true,
      dateCreation: DateTime.parse(json['dateCreation'] as String),
    );
  }

  /// Sérialisation complète (contrairement à [toRequestJson], qui omet
  /// `id`/`dateCreation`/`chantiersAssignes`/`initiales` non modifiables par
  /// une requête) — utilisée pour persister la session courante en local
  /// (voir [SessionService]) puis la restaurer via [Utilisateur.fromJson].
  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'role': role.name,
        'entrepriseId': entrepriseId,
        'chantiersAssignes': chantiersAssignes,
        'initiales': initiales,
        'email': email,
        'telephone': telephone,
        'actif': actif,
        'dateCreation': dateCreation.toIso8601String(),
      };

  Map<String, dynamic> toRequestJson() => {
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
        'role': role.name,
        'entrepriseId': entrepriseId,
        'actif': actif,
      };

  String get nomComplet => prenom.isEmpty ? nom : '$prenom $nom';
}
