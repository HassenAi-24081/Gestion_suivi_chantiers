package com.suivichantiers.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

/**
 * Corps de requête pour "Modifier mes informations" (écran Profil,
 * self-service — voir UtilisateurController#modifierMonProfil). Volontairement
 * plus restreint que {@link UtilisateurRequest} : ni rôle, ni entrepriseId,
 * ni statut actif — un utilisateur ne peut modifier que sa propre identité
 * de base, jamais ses droits ni son rattachement à une entreprise.
 */
public record ModifierProfilRequest(
        @NotBlank String nom,
        String prenom,
        @NotBlank @Email String email,
        String telephone
) {
}
