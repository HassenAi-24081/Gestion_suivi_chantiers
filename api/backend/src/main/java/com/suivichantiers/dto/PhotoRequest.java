package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.util.List;

/**
 * `idClientSync` permet la déduplication des envois de la file de
 * synchronisation offline-first (§10.1) : un ré-envoi avec le même id ne
 * crée pas de doublon côté serveur (voir PhotoService), même principe que
 * RapportJournalierRequest.
 */
public record PhotoRequest(
        @NotNull String chantierId,
        @NotNull String rapportId,
        String tacheId,
        @NotBlank String url,
        Double latitude,
        Double longitude,
        List<String> annotations,
        String idClientSync
) {
}
