package com.suivichantiers.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;

import java.time.LocalDate;
import java.util.List;

public record ChantierRequest(
        /**
         * Renseigné uniquement quand un Super Admin crée un chantier pour le
         * compte d'une entreprise (il n'appartient lui-même à aucune
         * entreprise). Ignoré pour tout autre rôle : leur chantier est
         * toujours rattaché à leur propre entreprise, jamais à celle
         * indiquée dans la requête (voir ChantierService#creer) — un champ
         * client ne doit jamais pouvoir faire déborder un chantier hors de
         * l'entreprise de son auteur.
         */
        String entrepriseId,
        @NotBlank String nom,
        String description,
        @NotBlank String adresse,
        Double latitude,
        Double longitude,
        @NotNull LocalDate dateDebut,
        @NotNull LocalDate dateFin,
        @NotNull @PositiveOrZero Double budget,
        String statut,
        /**
         * Conducteur de travaux responsable du chantier — obligatoire à la
         * création comme à la mise à jour (voir Chantier#conducteur). Doit
         * référencer un utilisateur de rôle CONDUCTEUR appartenant à la
         * même entreprise que le chantier (voir ChantierService).
         */
        @NotBlank String conducteurId,
        Double seuilAlerteBudget,
        Double toleranceRetard,
        List<String> equipeIds
) {
}
