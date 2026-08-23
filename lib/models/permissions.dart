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
  budgetConsulter,
  photosGerer,
  alertesConsulter,
  equipeConsulter,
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
    Permission.equipeConsulter,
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
    Permission.budgetConsulter,
    Permission.alertesConsulter,
    Permission.equipeConsulter,
  },
  RoleUtilisateur.conducteur: {
    Permission.chantiersConsulter,
    Permission.tachesConsulter,
    Permission.tachesGerer,
    Permission.rapportsConsulter,
    Permission.rapportsValider,
    Permission.photosGerer,
    Permission.depensesCreer,
    Permission.budgetConsulter,
    Permission.alertesConsulter,
    Permission.equipeConsulter,
  },
  // CHEF_CHANTIER : alertesConsulter et equipeConsulter ajoutés pour rester
  // synchronisé avec RolePermissionInitializer côté serveur — ce rôle a
  // accès aux mêmes onglets Planning/Alertes que Conducteur et Ingénieur
  // dans l'app (voir AccueilScreen/ChantierDetailScreen). Contrairement au
  // Conducteur, il ne peut ni créer de dépense (depensesCreer réservé au
  // Conducteur) ni consulter l'onglet Budget (budgetConsulter réservé à
  // Admin Entreprise / Conducteur — voir ChantierDetailScreen).
  RoleUtilisateur.chefChantier: {
    Permission.chantiersConsulter,
    Permission.tachesConsulter,
    Permission.rapportsConsulter,
    Permission.rapportsCreer,
    Permission.photosGerer,
    Permission.alertesConsulter,
    Permission.equipeConsulter,
  },
  RoleUtilisateur.ingenieur: {
    Permission.chantiersConsulter,
    Permission.tachesConsulter,
    Permission.tachesGerer,
    Permission.rapportsConsulter,
    Permission.rapportsCreer,
    Permission.photosGerer,
    Permission.alertesConsulter,
    Permission.equipeConsulter,
  },
  // CLIENT : accès volontairement limité à la consultation des chantiers
  // (avancement, photos) — pas de planning interne, de rapports
  // journaliers, de budget (budgetConsulter réservé à Admin Entreprise /
  // Conducteur), d'annuaire ni d'alertes internes. Voir AccueilScreen /
  // ChantierDetailScreen pour le masquage cohérent des onglets
  // correspondants.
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
