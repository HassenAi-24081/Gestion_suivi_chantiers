import 'utilisateur.dart';

/// Miroir de `model/enums/Permission.java` côté Spring Boot. Utilisé
/// uniquement pour adapter l'affichage (pages/actions visibles) au rôle de
/// l'utilisateur connecté — ce n'est PAS le contrôle qui fait foi : le
/// backend revérifie systématiquement chaque permission via `@PreAuthorize`
/// sur chaque endpoint (voir RapportJournalierController et les autres
/// contrôleurs), afin qu'un appel direct à l'API ne puisse pas contourner
/// les règles ci-dessous.
enum Permission {
  plateformeGerer,
  entreprisesGerer,
  entreprisesValider,
  utilisateursGererGlobal,
  entrepriseUtilisateursGerer,
  entrepriseProjetsGerer,
  chantiersConsulter,
  chantiersGerer,
  tachesConsulter,
  tachesGerer,
  rapportsConsulter,
  rapportsCreer,
  rapportsValider,
  depensesCreer,
  depensesValider,
  photosGerer,
  alertesConsulter,
}

/// Miroir de `config/RolePermissionInitializer.java` (jeu de permissions
/// par défaut affecté à chaque rôle au démarrage du backend). À maintenir
/// synchronisé avec le serveur si ce fichier évolue côté API.
const Map<RoleUtilisateur, Set<Permission>> _permissionsParRole = {
  RoleUtilisateur.superAdmin: {
    Permission.plateformeGerer,
    Permission.entreprisesGerer,
    Permission.entreprisesValider,
    Permission.utilisateursGererGlobal,
    Permission.chantiersConsulter,
    Permission.chantiersGerer,
    Permission.alertesConsulter,
  },
  RoleUtilisateur.adminEntreprise: {
    Permission.entrepriseUtilisateursGerer,
    Permission.entrepriseProjetsGerer,
    Permission.chantiersConsulter,
    Permission.chantiersGerer,
    Permission.tachesConsulter,
    Permission.tachesGerer,
    Permission.rapportsConsulter,
    Permission.rapportsValider,
    Permission.depensesValider,
    Permission.alertesConsulter,
  },
  RoleUtilisateur.conducteur: {
    Permission.chantiersConsulter,
    Permission.tachesConsulter,
    Permission.tachesGerer,
    Permission.rapportsConsulter,
    Permission.rapportsValider,
    Permission.photosGerer,
    Permission.depensesCreer,
    Permission.alertesConsulter,
  },
  RoleUtilisateur.chefChantier: {
    Permission.chantiersConsulter,
    Permission.tachesConsulter,
    Permission.rapportsConsulter,
    Permission.rapportsCreer,
    Permission.photosGerer,
    Permission.depensesCreer,
  },
  RoleUtilisateur.ingenieur: {
    Permission.chantiersConsulter,
    Permission.tachesConsulter,
    Permission.tachesGerer,
    Permission.rapportsConsulter,
    Permission.rapportsCreer,
    Permission.photosGerer,
    Permission.alertesConsulter,
  },
  RoleUtilisateur.client: {
    Permission.chantiersConsulter,
  },
};

extension UtilisateurPermissionsX on Utilisateur? {
  Set<Permission> get permissions =>
      this == null ? const {} : (_permissionsParRole[this!.role] ?? const {});

  bool can(Permission permission) => permissions.contains(permission);

  /// Un rôle d'encadrement (admin entreprise / super admin) peut agir pour
  /// le compte d'un autre utilisateur (ex. corriger un rapport à sa place),
  /// conformément à RapportJournalierService#ROLES_ENCADREMENT côté serveur.
  bool get estEncadrement =>
      this != null &&
      (this!.role == RoleUtilisateur.adminEntreprise ||
          this!.role == RoleUtilisateur.superAdmin);
}
