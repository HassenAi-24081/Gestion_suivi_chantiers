package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * Inscription publique (app mobile ou web classique). Le rôle SUPER_ADMIN
 * est explicitement refusé par AuthService#inscrire — sa création passe
 * uniquement par AdminAuthController#inscrireSuperAdmin, réservé à
 * l'interface d'administration web.
 */
public record RegisterRequest(
        @NotBlank String nom,
        String prenom,
        @NotBlank @Email String email,
        String telephone,
        @NotBlank @Size(min = 6, message = "Le mot de passe doit contenir au moins 6 caractères") String motDePasse,
        @NotBlank String role,
        /** Obligatoire pour tous les rôles hors SUPER_ADMIN — voir AuthService. */
        String entrepriseId
) {
}
