package com.suivichantiers.dto;

import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;

/**
 * Corps de requête pour créer/modifier un rapport journalier.
 * `idClientSync` permet la déduplication des envois de la file de
 * synchronisation offline-first (§10.1) : un ré-envoi avec le même id ne
 * crée pas de doublon côté serveur (voir RapportJournalierService).
 */
public record RapportJournalierRequest(
        @NotNull String chantierId,
        @NotNull String utilisateurId,
        @NotNull LocalDate date,
        String meteo,
        Integer effectif,
        String incidents,
        String observations,
        Boolean signe,
        Double avancementDuJour,
        String idClientSync
) {
}
