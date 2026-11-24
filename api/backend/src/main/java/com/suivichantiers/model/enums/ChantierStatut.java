package com.suivichantiers.model.enums;

/**
 * Statut de cycle de vie du chantier — persisté sur l'entité.
 * L'indicateur de santé (vert/orange/rouge) n'est PAS un statut persisté :
 * il est calculé côté service à partir de l'avancement et du budget
 * (voir ChantierService#calculerIndicateurSante, règles §12.1-12.3).
 */
public enum ChantierStatut {
    PLANIFIE,
    EN_COURS,
    SUSPENDU,
    TERMINE
}
