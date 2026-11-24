package com.suivichantiers.model.enums;

/**
 * Statut de validation d'un rapport journalier — distinct du statut de
 * synchronisation. Un rapport signé est immuable ; seul ce statut évolue
 * lors de sa validation par le conducteur de travaux (règle §12.5).
 */
public enum StatutValidationRapport {
    BROUILLON,
    EN_ATTENTE_VALIDATION,
    VALIDE,
    REJETE
}
