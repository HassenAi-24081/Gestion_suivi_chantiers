package com.suivichantiers.dto.auth;

import com.suivichantiers.dto.UtilisateurDto;

/** Réponse de connexion/inscription — profil utilisateur (pas d'authentification/jeton). */
public record AuthResponse(
        UtilisateurDto utilisateur
) {
    public static AuthResponse of(UtilisateurDto utilisateur) {
        return new AuthResponse(utilisateur);
    }
}
