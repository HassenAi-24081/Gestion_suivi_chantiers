package com.suivichantiers.dto;

import java.time.LocalDateTime;

/** Miroir JSON de l'entité Entreprise, exposé à l'app mobile et à l'admin web. */
public record EntrepriseDto(
        String id,
        String nom,
        String adresse,
        String telephone,
        String email,
        LocalDateTime dateCreation,
        String documentJustificatifUrl,
        String documentJustificatifNom,
        LocalDateTime documentSoumisLe,
        String statutValidation,
        String valideParId,
        LocalDateTime dateValidation,
        String motifRejet
) {
}
