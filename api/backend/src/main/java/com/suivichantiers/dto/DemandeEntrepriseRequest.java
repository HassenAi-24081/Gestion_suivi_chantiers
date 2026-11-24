package com.suivichantiers.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

/**
 * Corps de requête pour le dépôt public d'une demande de création
 * d'entreprise. Le document justificatif est déjà téléversé côté client
 * (ex. Firebase Storage) ; seule son URL (et son nom d'origine) transite
 * ici — même convention que EntrepriseRequest.
 */
public record DemandeEntrepriseRequest(
        @NotBlank String nomEntreprise,
        String adresse,
        String telephone,
        @NotBlank @Email String contactEmail,
        @NotBlank String responsableNom,
        String responsablePrenom,
        String responsableNumero,
        @NotBlank @Email String responsableEmail,
        @NotBlank String documentJustificatifUrl,
        String documentJustificatifNom
) {
}
