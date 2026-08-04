package com.suivichantiers.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;
import java.util.List;

public record TacheRequest(
        @NotNull String chantierId,
        @NotBlank String titre,
        String description,
        @NotNull LocalDate dateDebut,
        @NotNull LocalDate dateFin,
        @DecimalMin("0.0") @DecimalMax("100.0") Double avancement,
        String statut,
        String priorite,
        String responsableId,
        List<String> dependances
) {
}
