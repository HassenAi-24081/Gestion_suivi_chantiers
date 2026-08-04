package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.time.LocalDate;

public record DepenseRequest(
        @NotNull String chantierId,
        @NotNull String utilisateurId,
        @NotBlank String categorie,
        @NotNull @Positive Double montant,
        @NotNull LocalDate date,
        String justificatif,
        String statut
) {
}
