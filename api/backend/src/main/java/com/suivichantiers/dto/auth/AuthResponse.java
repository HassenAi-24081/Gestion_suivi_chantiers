package com.suivichantiers.dto.auth;

import com.suivichantiers.dto.UtilisateurDto;

/**
 * Réponse de connexion/inscription/rafraîchissement : profil utilisateur +
 * paire de jetons (§16.1).
 *
 * {@code accessToken} : JWT de courte durée de vie (voir
 * {@code jwt.access-token-expiration-ms}), à renvoyer dans l'en-tête
 * {@code Authorization: Bearer <accessToken>} de chaque requête protégée —
 * voir ApiConfig côté Flutter.
 *
 * {@code refreshToken} : jeton opaque de longue durée de vie (voir
 * {@code jwt.refresh-token-expiration-ms}), à conserver de façon sécurisée
 * (Keystore/Keychain — voir SessionService côté Flutter) et à échanger via
 * {@code POST /api/auth/refresh} pour obtenir un nouvel accessToken sans
 * redemander les identifiants, tant qu'il reste valide.
 */
public record AuthResponse(
        UtilisateurDto utilisateur,
        String accessToken,
        String refreshToken
) {
    public static AuthResponse of(UtilisateurDto utilisateur, String accessToken, String refreshToken) {
        return new AuthResponse(utilisateur, accessToken, refreshToken);
    }
}
