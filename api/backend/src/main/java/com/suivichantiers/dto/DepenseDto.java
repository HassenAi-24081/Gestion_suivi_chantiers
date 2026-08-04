package com.suivichantiers.dto;

import java.time.LocalDate;

/** Miroir JSON de frontend/lib/models/depense.dart#Depense. */
public record DepenseDto(
        String id,
        String chantierId,
        String utilisateurId,
        String categorie,
        double montant,
        LocalDate date,
        String justificatif,
        String statut
) {
}
