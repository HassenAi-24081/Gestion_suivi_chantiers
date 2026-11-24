package com.suivichantiers.dto;

/**
 * Résumé d'un chantier auquel un utilisateur est affecté, affiché dans la
 * fiche détail d'un utilisateur (page Utilisateurs, réservée à l'Admin
 * Entreprise — voir UtilisateurController#obtenir).
 */
public record ChantierResumeDto(
        String id,
        String nom,
        String statut
) {
}
