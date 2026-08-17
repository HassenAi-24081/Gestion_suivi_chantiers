package com.suivichantiers.dto;

import java.time.LocalDate;

/** Miroir JSON de frontend/lib/models/chantier.dart#Chantier. */
public record ChantierDto(
        String id,
        String entrepriseId,
        String nom,
        String description,
        String adresse,
        Double latitude,
        Double longitude,
        LocalDate dateDebut,
        LocalDate dateFin,
        double budget,
        String statut,
        double seuilAlerteBudget,
        double toleranceRetard,
        String conducteurId,
        String conducteurNom
) {
}
