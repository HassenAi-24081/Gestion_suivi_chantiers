package com.suivichantiers.dto.auth;

import com.suivichantiers.dto.UtilisateurDto;

/**
 * Réponse de connexion/inscription : profil utilisateur + jeton JWT
 * (§16.1) à renvoyer dans l'en-tête {@code Authorization: Bearer <token>}
 * de chaque requête suivante — voir ApiConfig côté Flutter.
 */
public record AuthResponse(
        UtilisateurDto utilisateur,
        String token
) {
    public static AuthResponse of(UtilisateurDto utilisateur, String token) {
        return new AuthResponse(utilisateur, token);
    }
}
