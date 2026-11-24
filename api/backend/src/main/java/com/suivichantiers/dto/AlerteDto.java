package com.suivichantiers.dto;

import java.time.LocalDateTime;

/** Miroir JSON de frontend/lib/models/alerte.dart#Alerte. */
public record AlerteDto(
        String id,
        String chantierId,
        String chantierNom,
        String utilisateurId,
        String type,
        double seuil,
        String message,
        LocalDateTime dateDeclenchement,
        boolean lue
) {
}
