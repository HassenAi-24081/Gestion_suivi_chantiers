package com.suivichantiers.dto;

import java.util.List;

/**
 * Agrégats calculés côté service pour un chantier — équivalent serveur de
 * frontend/lib/logic/regles_metier.dart (§12.1-12.3), exposés via
 * GET /api/chantiers/{id}/indicateurs pour alimenter dashboard, courbe en S
 * et badge de santé sans dupliquer la logique côté mobile.
 */
public record ChantierIndicateursDto(
        String chantierId,
        double avancementReel,
        double avancementTheorique,
        double budgetRealise,
        double tauxConsommationBudget,
        String indicateurSante,
        List<Double> courbePlanifiee,
        List<Double> courbeReelle
) {
}
