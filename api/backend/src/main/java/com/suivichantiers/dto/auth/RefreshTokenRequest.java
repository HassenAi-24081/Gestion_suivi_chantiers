package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.NotBlank;

/** Corps commun à {@code POST /api/auth/refresh} et {@code POST /api/auth/logout}. */
public record RefreshTokenRequest(
        @NotBlank String refreshToken
) {
}
