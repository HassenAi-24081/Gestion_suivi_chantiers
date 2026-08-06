package com.suivichantiers.dto;

import java.time.LocalDateTime;
import java.util.List;

/** Miroir JSON de frontend/lib/models/utilisateur.dart#Utilisateur. */
public record UtilisateurDto(
        String id,
        String nom,
        String prenom,
        String role,
        String entrepriseId,
        List<String> chantiersAssignes,
        String initiales,
        String email,
        String telephone,
        boolean actif,
        LocalDateTime dateCreation
) {
}
