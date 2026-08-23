package com.suivichantiers.dto;

import java.util.List;

/**
 * Agrégats calculés côté service pour un chantier — équivalent serveur de
 * frontend/lib/logic/regles_metier.dart (§12.1-12.3), exposés via
 * GET /api/chantiers/{id}/indicateurs pour alimenter dashboard, courbe en S
 * et badge de santé sans dupliquer la logique côté mobile.
 *
 * budgetRealise / tauxConsommationBudget sont nullables : ChantierService
 * les renvoie à null pour un appelant qui n'a pas Permission#BUDGET_CONSULTER
 * (Chef de chantier, Ingénieur, Client, Super Admin), afin que les montants
 * ne transitent pas sur le réseau vers un rôle qui n'est pas censé les voir
 * — pas seulement masqués côté UI. indicateurSante reste calculé à partir du
 * budget réel en interne (voir ChantierService#indicateurSante) et exposé à
 * tous : c'est un simple statut vert/orange/rouge, sans montant.
 */
public record ChantierIndicateursDto(
        String chantierId,
        double avancementReel,
        double avancementTheorique,
        Double budgetRealise,
        Double tauxConsommationBudget,
        String indicateurSante,
        List<Double> courbePlanifiee,
        List<Double> courbeReelle
) {
}
