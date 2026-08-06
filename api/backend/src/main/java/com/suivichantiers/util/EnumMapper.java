package com.suivichantiers.util;

import com.suivichantiers.model.enums.*;

/**
 * Convertit les enums Java (SNAKE_CASE) vers/depuis les chaînes attendues
 * par les enums Dart côté mobile (lowerCamelCase), pour que le JSON échangé
 * avec l'app Flutter corresponde exactement aux `enum` définis dans
 * frontend/lib/models/*.dart (voir ex. Utilisateur.fromJson).
 */
public final class EnumMapper {

    private EnumMapper() {
    }

    // ---- RoleType <-> RoleUtilisateur ----
    // NB : DIRECTION a été renommé ADMIN_ENTREPRISE côté serveur. Le mobile
    // (frontend/lib/models/utilisateur.dart) doit être mis à jour en
    // conséquence pour rester synchronisé avec ce mapping.
    public static String roleToDart(RoleType role) {
        if (role == null) return null;
        return switch (role) {
            case SUPER_ADMIN -> "superAdmin";
            case ADMIN_ENTREPRISE -> "adminEntreprise";
            case CHEF_CHANTIER -> "chefChantier";
            case CONDUCTEUR -> "conducteur";
            case INGENIEUR -> "ingenieur";
            case CLIENT -> "client";
        };
    }

    public static RoleType roleFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "superAdmin" -> RoleType.SUPER_ADMIN;
            case "adminEntreprise", "direction" -> RoleType.ADMIN_ENTREPRISE;
            case "chefChantier" -> RoleType.CHEF_CHANTIER;
            case "conducteur" -> RoleType.CONDUCTEUR;
            case "ingenieur" -> RoleType.INGENIEUR;
            case "client" -> RoleType.CLIENT;
            default -> throw new IllegalArgumentException("Rôle inconnu : " + value);
        };
    }

    // ---- ChantierStatut ----
    public static String chantierStatutToDart(ChantierStatut statut) {
        if (statut == null) return null;
        return switch (statut) {
            case PLANIFIE -> "planifie";
            case EN_COURS -> "enCours";
            case SUSPENDU -> "suspendu";
            case TERMINE -> "termine";
        };
    }

    public static ChantierStatut chantierStatutFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "planifie" -> ChantierStatut.PLANIFIE;
            case "enCours" -> ChantierStatut.EN_COURS;
            case "suspendu" -> ChantierStatut.SUSPENDU;
            case "termine" -> ChantierStatut.TERMINE;
            default -> throw new IllegalArgumentException("Statut chantier inconnu : " + value);
        };
    }

    // ---- TacheStatut ----
    public static String tacheStatutToDart(TacheStatut statut) {
        if (statut == null) return null;
        return switch (statut) {
            case A_FAIRE -> "aFaire";
            case EN_COURS -> "enCours";
            case TERMINEE -> "terminee";
        };
    }

    public static TacheStatut tacheStatutFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "aFaire" -> TacheStatut.A_FAIRE;
            case "enCours" -> TacheStatut.EN_COURS;
            case "terminee" -> TacheStatut.TERMINEE;
            default -> throw new IllegalArgumentException("Statut tâche inconnu : " + value);
        };
    }

    // ---- TachePriorite ----
    public static String tachePrioriteToDart(TachePriorite priorite) {
        if (priorite == null) return null;
        return switch (priorite) {
            case BASSE -> "basse";
            case NORMALE -> "normale";
            case HAUTE -> "haute";
            case CRITIQUE -> "critique";
        };
    }

    public static TachePriorite tachePrioriteFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "basse" -> TachePriorite.BASSE;
            case "normale" -> TachePriorite.NORMALE;
            case "haute" -> TachePriorite.HAUTE;
            case "critique" -> TachePriorite.CRITIQUE;
            default -> throw new IllegalArgumentException("Priorité tâche inconnue : " + value);
        };
    }

    // ---- StatutDepense ----
    public static String statutDepenseToDart(StatutDepense statut) {
        if (statut == null) return null;
        return switch (statut) {
            case EN_ATTENTE -> "enAttente";
            case VALIDEE -> "validee";
            case REFUSEE -> "refusee";
        };
    }

    public static StatutDepense statutDepenseFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "enAttente" -> StatutDepense.EN_ATTENTE;
            case "validee" -> StatutDepense.VALIDEE;
            case "refusee" -> StatutDepense.REFUSEE;
            default -> throw new IllegalArgumentException("Statut dépense inconnu : " + value);
        };
    }

    // ---- StatutSynchronisation ----
    public static String statutSyncToDart(StatutSynchronisation statut) {
        if (statut == null) return null;
        return switch (statut) {
            case OFFLINE -> "offline";
            case SYNCING -> "syncing";
            case SYNCED -> "synced";
        };
    }

    public static StatutSynchronisation statutSyncFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "offline" -> StatutSynchronisation.OFFLINE;
            case "syncing" -> StatutSynchronisation.SYNCING;
            case "synced" -> StatutSynchronisation.SYNCED;
            default -> throw new IllegalArgumentException("Statut synchronisation inconnu : " + value);
        };
    }

    // ---- StatutValidationRapport ----
    public static String statutValidationToDart(StatutValidationRapport statut) {
        if (statut == null) return null;
        return switch (statut) {
            case BROUILLON -> "brouillon";
            case EN_ATTENTE_VALIDATION -> "enAttenteValidation";
            case VALIDE -> "valide";
            case REJETE -> "rejete";
        };
    }

    public static StatutValidationRapport statutValidationFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "brouillon" -> StatutValidationRapport.BROUILLON;
            case "enAttenteValidation" -> StatutValidationRapport.EN_ATTENTE_VALIDATION;
            case "valide" -> StatutValidationRapport.VALIDE;
            case "rejete" -> StatutValidationRapport.REJETE;
            default -> throw new IllegalArgumentException("Statut validation rapport inconnu : " + value);
        };
    }

    // ---- TypeAlerte ----
    public static String typeAlerteToDart(TypeAlerte type) {
        if (type == null) return null;
        return switch (type) {
            case RETARD -> "retard";
            case BUDGET -> "budget";
        };
    }

    public static TypeAlerte typeAlerteFromDart(String value) {
        if (value == null) return null;
        return switch (value) {
            case "retard" -> TypeAlerte.RETARD;
            case "budget" -> TypeAlerte.BUDGET;
            default -> throw new IllegalArgumentException("Type alerte inconnu : " + value);
        };
    }

    // ---- Indicateur de santé (calculé, pas persisté — voir ChantierService) ----
    public static String indicateurToDart(Indicateur indicateur) {
        if (indicateur == null) return null;
        return switch (indicateur) {
            case OK -> "ok";
            case VIGILANCE -> "vigilance";
            case CRITIQUE -> "critique";
        };
    }

    /** Indicateur de santé chantier — miroir de l'enum Dart `Indicateur` (theme/app_theme.dart). */
    public enum Indicateur { OK, VIGILANCE, CRITIQUE }
}
