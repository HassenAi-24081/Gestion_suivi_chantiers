package com.suivichantiers.dto.auth;

import com.suivichantiers.dto.UtilisateurDto;

/** Réponse de connexion/inscription — jeton JWT + profil utilisateur. */
public record AuthResponse(
        String token,
        String type,
        UtilisateurDto utilisateur
) {
    public static AuthResponse of(String token, UtilisateurDto utilisateur) {
        return new AuthResponse(token, "Bearer", utilisateur);
    }
}
