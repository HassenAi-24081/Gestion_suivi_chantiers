package com.suivichantiers.model.enums;

/**
 * Permissions applicatives, associées à un ou plusieurs rôles via la table
 * de jointure role_permissions (voir Role#permissions et
 * config.RolePermissionInitializer pour l'affectation par défaut).
 */
public enum Permission {

    // Périmètre plateforme (Super Admin)
    PLATEFORME_GERER,
    ENTREPRISES_GERER,
    ENTREPRISES_VALIDER,
    UTILISATEURS_GERER_GLOBAL,

    // Périmètre entreprise (Admin Entreprise)
    ENTREPRISE_UTILISATEURS_GERER,
    ENTREPRISE_PROJETS_GERER,

    // Chantiers / tâches
    CHANTIERS_CONSULTER,
    CHANTIERS_GERER,
    TACHES_CONSULTER,
    TACHES_GERER,

    // Rapports journaliers
    RAPPORTS_CONSULTER,
    RAPPORTS_CREER,
    RAPPORTS_VALIDER,

    // Dépenses
    DEPENSES_CREER,
    DEPENSES_VALIDER,

    // Consultation du budget (liste des dépenses, répartition par
    // catégorie) — distinct de DEPENSES_CREER/DEPENSES_VALIDER qui portent
    // sur la saisie/validation. Réservé à Admin Entreprise et Conducteur
    // (voir RolePermissionInitializer) ; Chef de chantier, Ingénieur,
    // Client et Super Admin n'y ont pas accès.
    BUDGET_CONSULTER,

    // Photos et alertes
    PHOTOS_GERER,
    ALERTES_CONSULTER,

    // Annuaire en lecture seule (noms/coordonnées des collègues de
    // l'entreprise) — utilisé par les écrans Planning (Gantt), Tâches et
    // Équipe pour afficher les responsables assignés. Distinct de
    // ENTREPRISE_UTILISATEURS_GERER/UTILISATEURS_GERER_GLOBAL qui portent
    // sur la GESTION des comptes (créer/modifier/désactiver), réservée aux
    // rôles d'encadrement — voir UtilisateurController.
    EQUIPE_CONSULTER
}
