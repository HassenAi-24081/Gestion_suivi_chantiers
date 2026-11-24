package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * Étape 3 de {@code POST /api/auth/reinitialiser-mot-de-passe}.
 *
 * CHANGEMENT (§ séparation Vérification du code / Réinitialisation) :
 * cette étape ne prend plus {@code email} ni {@code code} — uniquement le
 * {@code resetToken} obtenu à l'étape 2 (VerifyResetCodeResponse) après
 * vérification réussie du code, et le nouveau mot de passe. Le resetToken
 * est à usage unique et expire après 10 minutes (voir
 * PasswordResetTokenService), ce qui rend l'écran « Nouveau mot de passe »
 * totalement indépendant de l'écran « Code de vérification » qui le
 * précède.
 */
public record ResetPasswordRequest(
        @NotBlank String resetToken,
        @NotBlank @Size(min = 8, message = "Le mot de passe doit contenir au moins 8 caractères") String nouveauMotDePasse
) {
}
