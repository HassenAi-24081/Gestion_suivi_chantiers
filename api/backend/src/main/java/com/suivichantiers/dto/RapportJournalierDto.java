package com.suivichantiers.dto;

import java.time.LocalDate;

/** Miroir JSON de frontend/lib/models/rapport_journalier.dart#RapportJournalier. */
public record RapportJournalierDto(
        String id,
        String chantierId,
        String utilisateurId,
        LocalDate date,
        String meteo,
        Integer effectif,
        String incidents,
        String observations,
        boolean signe,
        String statutSync,
        String statutValidation,
        double avancementDuJour
) {
}
