package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

/** Étape 1 de l'écran « Mot de passe oublié » : demande d'un code de réinitialisation. */
public record ForgotPasswordRequest(
        @NotBlank @Email String email
) {
}
