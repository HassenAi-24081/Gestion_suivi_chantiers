package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Étape 2 de l'écran « Mot de passe oublié » : code reçu + nouveau mot de passe. */
public record ResetPasswordRequest(
        @NotBlank @Email String email,
        @NotBlank String code,
        @NotBlank @Size(min = 6, message = "Le mot de passe doit contenir au moins 6 caractères") String nouveauMotDePasse
) {
}
