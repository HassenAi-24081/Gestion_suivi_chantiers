package com.suivichantiers.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

/** Corps de requête pour créer/modifier un Utilisateur (hors mot de passe — voir AuthController). */
public record UtilisateurRequest(
        @NotBlank String nom,
        String prenom,
        @NotBlank @Email String email,
        String telephone,
        @NotBlank String role,
        String entrepriseId,
        Boolean actif
) {
}
