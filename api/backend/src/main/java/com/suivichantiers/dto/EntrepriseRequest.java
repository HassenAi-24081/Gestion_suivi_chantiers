package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;

/**
 * Corps de requête pour l'inscription d'une entreprise. Le document
 * justificatif est déjà téléversé côté client (ex. Firebase Storage) ;
 * seule son URL (et son nom d'origine) transite ici.
 */
public record EntrepriseRequest(
        @NotBlank String nom,
        String adresse,
        String telephone,
        String email,
        @NotBlank String documentJustificatifUrl,
        String documentJustificatifNom
) {
}
