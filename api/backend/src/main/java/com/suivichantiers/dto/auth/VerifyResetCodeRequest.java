package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/**
 * Étape 2 de {@code POST /api/auth/verifier-code-reinitialisation} : le
 * code reçu par email, pour l'adresse qui l'a demandé. Ne contient PAS le
 * nouveau mot de passe — voir ResetPasswordRequest pour l'étape 3,
 * volontairement séparée (§ sécurité écran Code de vérification).
 */
public record VerifyResetCodeRequest(
        @NotBlank @Email String email,
        @NotBlank @Pattern(regexp = "\\d{6}", message = "Le code doit contenir exactement 6 chiffres") String code
) {
}
