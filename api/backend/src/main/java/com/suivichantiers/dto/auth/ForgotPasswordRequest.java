package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

/** Étape 1 de {@code POST /api/auth/mot-de-passe-oublie} : seule l'adresse email est demandée. */
public record ForgotPasswordRequest(
        @NotBlank @Email String email
) {
}
