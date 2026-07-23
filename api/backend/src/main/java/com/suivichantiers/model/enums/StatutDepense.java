package com.suivichantiers.model.enums;

/**
 * Seules les dépenses au statut VALIDEE sont comptabilisées dans le budget
 * consommé (règle de gestion §12.3).
 */
public enum StatutDepense {
    EN_ATTENTE,
    VALIDEE,
    REFUSEE
}
