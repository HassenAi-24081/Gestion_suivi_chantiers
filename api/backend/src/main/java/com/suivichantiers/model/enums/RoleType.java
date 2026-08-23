package com.suivichantiers.model.enums;

/**
 * Rôles applicatifs — miroir de RoleUtilisateur côté Flutter
 * (frontend/lib/models/utilisateur.dart).
 *
 * SUPER_ADMIN : gère l'ensemble de la plateforme et des entreprises. Ne peut
 * être créé que via l'interface d'administration web dédiée (jamais depuis
 * l'application mobile) — voir AdminAuthController.
 *
 * ADMIN_ENTREPRISE (anciennement DIRECTION) : gère les utilisateurs et les
 * projets au sein de sa propre entreprise (Entreprise,
 * §Utilisateur.entreprise).
 */
public enum RoleType {
    SUPER_ADMIN,
    ADMIN_ENTREPRISE,
    CONDUCTEUR,
    CHEF_CHANTIER,
    INGENIEUR,
    CLIENT
}
