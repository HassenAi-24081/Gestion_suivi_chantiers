package com.suivichantiers.exception;

import java.time.LocalDateTime;
import java.util.List;

/** Corps de réponse d'erreur homogène pour toute l'API. */
public record ApiError(
        LocalDateTime horodatage,
        int statut,
        String erreur,
        String message,
        List<String> details
) {
    public static ApiError of(int statut, String erreur, String message) {
        return new ApiError(LocalDateTime.now(), statut, erreur, message, List.of());
    }

    public static ApiError of(int statut, String erreur, String message, List<String> details) {
        return new ApiError(LocalDateTime.now(), statut, erreur, message, details);
    }
}
