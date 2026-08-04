package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;

import java.time.LocalDate;
import java.util.List;

public record ChantierRequest(
        @NotBlank String nom,
        String description,
        @NotBlank String adresse,
        Double latitude,
        Double longitude,
        @NotNull LocalDate dateDebut,
        @NotNull LocalDate dateFin,
        @NotNull @PositiveOrZero Double budget,
        String statut,
        Double seuilAlerteBudget,
        Double toleranceRetard,
        List<String> equipeIds
) {
}
