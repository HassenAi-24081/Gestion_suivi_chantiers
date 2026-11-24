package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;

/** Corps de requête pour le rejet d'une entreprise par un Super Admin. */
public record EntrepriseRejetRequest(
        @NotBlank String motif
) {
}
