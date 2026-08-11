package com.suivichantiers.dto;

/**
 * Résumé d'une tâche assignée, affiché dans la fiche détail d'un
 * utilisateur (page Utilisateurs, réservée à l'Admin Entreprise — voir
 * UtilisateurController#obtenir).
 */
public record TacheResumeDto(
        String id,
        String titre,
        String statut,
        String chantierId,
        String chantierNom
) {
}
