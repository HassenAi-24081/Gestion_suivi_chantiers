package com.suivichantiers.dto;

import java.time.LocalDateTime;
import java.util.List;

/** Miroir JSON de frontend/lib/models/photo_chantier.dart#PhotoChantier. */
public record PhotoDto(
        String id,
        String chantierId,
        String rapportId,
        String tacheId,
        String tacheNom,
        String url,
        Double latitude,
        Double longitude,
        LocalDateTime horodatage,
        List<String> annotations
) {
}
