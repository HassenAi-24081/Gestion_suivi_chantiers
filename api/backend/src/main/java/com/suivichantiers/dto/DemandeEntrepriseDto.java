package com.suivichantiers.dto;

import java.time.LocalDateTime;

/** Miroir JSON de l'entité DemandeEntreprise, exposé à l'interface d'administration. */
public record DemandeEntrepriseDto(
        String id,
        String nomEntreprise,
        String adresse,
        String telephone,
        String contactEmail,
        String responsableNom,
        String responsablePrenom,
        String responsableNumero,
        String responsableEmail,
        String documentJustificatifUrl,
        String documentJustificatifNom,
        LocalDateTime dateCreation,
        String statutValidation,
        String valideParId,
        LocalDateTime dateValidation,
        String motifRejet
) {
}
