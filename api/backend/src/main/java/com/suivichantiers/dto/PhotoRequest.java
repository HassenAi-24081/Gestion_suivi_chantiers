package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.util.List;

public record PhotoRequest(
        @NotNull String chantierId,
        @NotNull String rapportId,
        String tacheId,
        @NotBlank String url,
        Double latitude,
        Double longitude,
        List<String> annotations
) {
}
