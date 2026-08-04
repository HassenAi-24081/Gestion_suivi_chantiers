package com.suivichantiers.dto;

import java.time.LocalDate;
import java.util.List;

/** Miroir JSON de frontend/lib/models/tache.dart#Tache. */
public record TacheDto(
        String id,
        String chantierId,
        String titre,
        String description,
        LocalDate dateDebut,
        LocalDate dateFin,
        double avancement,
        String statut,
        String priorite,
        String responsableId,
        List<String> dependances
) {
}
