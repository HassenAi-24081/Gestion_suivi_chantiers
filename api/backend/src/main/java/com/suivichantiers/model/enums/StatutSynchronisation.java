package com.suivichantiers.model.enums;

/**
 * Statut de synchronisation d'un rapport créé côté mobile en mode
 * offline-first (voir document de conception §10).
 */
public enum StatutSynchronisation {
    OFFLINE,
    SYNCING,
    SYNCED
}
