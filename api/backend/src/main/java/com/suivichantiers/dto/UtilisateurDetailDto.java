package com.suivichantiers.dto;

import java.util.List;

/**
 * Fiche détail d'un utilisateur — consultée par l'Admin Entreprise depuis
 * la page Utilisateurs (voir UtilisateurController#obtenir /
 * UtilisateurService#obtenirDetail). Étend UtilisateurDto (nom complet,
 * email, téléphone, etc.) avec ses tâches et chantiers assignés.
 */
public record UtilisateurDetailDto(
        UtilisateurDto utilisateur,
        List<TacheResumeDto> tachesAssignees,
        List<ChantierResumeDto> chantiersAssignes
) {
}
