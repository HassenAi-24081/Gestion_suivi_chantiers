package com.suivichantiers.dto.auth;

/**
 * Réponse de l'étape 2 : un jeton opaque à courte durée de vie (10 min,
 * usage unique — voir PasswordResetTokenService) prouvant que le code a
 * été vérifié. L'écran « Nouveau mot de passe » (étape 3) le renvoie tel
 * quel dans ResetPasswordRequest, sans avoir à re-manipuler le code.
 */
public record VerifyResetCodeResponse(
        String resetToken
) {
}
