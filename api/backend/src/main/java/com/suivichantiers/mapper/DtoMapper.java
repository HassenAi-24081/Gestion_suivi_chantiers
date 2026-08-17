package com.suivichantiers.mapper;

import com.suivichantiers.dto.*;
import com.suivichantiers.model.*;
import com.suivichantiers.util.EnumMapper;

import java.util.List;
import java.util.Locale;

/**
 * Conversion Entité JPA <-> DTO, dans les deux sens où c'est utile.
 * Centralisé ici (plutôt que dans chaque service) pour garder un seul
 * endroit qui connaisse le contrat JSON exact attendu par l'app Flutter
 * (voir frontend/lib/models/*.dart).
 */
public final class DtoMapper {

    private DtoMapper() {
    }

    // ---------------- Utilisateur ----------------

    public static UtilisateurDto toDto(Utilisateur u) {
        List<String> chantiersIds = u.getChantiersAffectes() == null
                ? List.of()
                : u.getChantiersAffectes().stream().map(c -> c.getId().toString()).toList();
        return new UtilisateurDto(
                u.getId().toString(),
                u.getNom(),
                u.getPrenom(),
                EnumMapper.roleToDart(u.getRole() != null ? u.getRole().getNom() : null),
                u.getEntreprise() != null ? u.getEntreprise().getId().toString() : null,
                chantiersIds,
                initiales(u.getNom(), u.getPrenom()),
                u.getEmail(),
                u.getTelephone(),
                u.isActif(),
                u.getDateCreation()
        );
    }

    // ---------------- Entreprise ----------------

    public static EntrepriseDto toDto(Entreprise e) {
        return new EntrepriseDto(
                e.getId().toString(),
                e.getNom(),
                e.getAdresse(),
                e.getTelephone(),
                e.getEmail(),
                e.getDateCreation(),
                e.getDocumentJustificatifUrl(),
                e.getDocumentJustificatifNom(),
                e.getDocumentSoumisLe(),
                e.getStatutValidation().name(),
                e.getValidePar() != null ? e.getValidePar().getId().toString() : null,
                e.getDateValidation(),
                e.getMotifRejet()
        );
    }

    // ---------------- DemandeEntreprise ----------------

    public static DemandeEntrepriseDto toDto(DemandeEntreprise d) {
        return new DemandeEntrepriseDto(
                d.getId().toString(),
                d.getNomEntreprise(),
                d.getAdresse(),
                d.getTelephone(),
                d.getContactEmail(),
                d.getResponsableNom(),
                d.getResponsablePrenom(),
                d.getResponsableNumero(),
                d.getResponsableEmail(),
                d.getDocumentJustificatifUrl(),
                d.getDocumentJustificatifNom(),
                d.getDateCreation(),
                d.getStatutValidation().name(),
                d.getValidePar() != null ? d.getValidePar().getId().toString() : null,
                d.getDateValidation(),
                d.getMotifRejet()
        );
    }

    private static String initiales(String nom, String prenom) {
        String i1 = (prenom != null && !prenom.isBlank()) ? prenom.trim().substring(0, 1) : "";
        String i2 = (nom != null && !nom.isBlank()) ? nom.trim().substring(0, 1) : "";
        return (i1 + i2).toUpperCase(Locale.ROOT);
    }

    // ---------------- Chantier ----------------

    public static ChantierDto toDto(Chantier c) {
        return new ChantierDto(
                c.getId().toString(),
                c.getEntreprise() != null ? c.getEntreprise().getId().toString() : null,
                c.getNom(),
                c.getDescription(),
                c.getAdresse(),
                c.getLatitude(),
                c.getLongitude(),
                c.getDateDebut(),
                c.getDateFin(),
                c.getBudget().doubleValue(),
                EnumMapper.chantierStatutToDart(c.getStatut()),
                c.getSeuilAlerteBudget(),
                c.getToleranceRetard(),
                c.getConducteur() != null ? c.getConducteur().getId().toString() : null,
                c.getConducteur() != null ? nomComplet(c.getConducteur()) : null
        );
    }

    private static String nomComplet(Utilisateur u) {
        String prenom = u.getPrenom() != null ? u.getPrenom().trim() : "";
        String nom = u.getNom() != null ? u.getNom().trim() : "";
        return (prenom + " " + nom).trim();
    }

    // ---------------- Tache ----------------

    public static TacheDto toDto(Tache t) {
        List<String> deps = t.getDependances() == null
                ? List.of()
                : t.getDependances().stream().map(d -> d.getId().toString()).toList();
        return new TacheDto(
                t.getId().toString(),
                t.getChantier().getId().toString(),
                t.getTitre(),
                t.getDescription(),
                t.getDateDebut(),
                t.getDateFin(),
                t.getAvancement(),
                EnumMapper.tacheStatutToDart(t.getStatut()),
                EnumMapper.tachePrioriteToDart(t.getPriorite()),
                t.getResponsable() != null ? t.getResponsable().getId().toString() : null,
                deps
        );
    }

    // ---------------- RapportJournalier ----------------

    public static RapportJournalierDto toDto(RapportJournalier r) {
        return new RapportJournalierDto(
                r.getId().toString(),
                r.getChantier().getId().toString(),
                r.getUtilisateur().getId().toString(),
                r.getDate(),
                r.getMeteo(),
                r.getEffectif(),
                r.getIncidents(),
                r.getObservations(),
                r.isSigne(),
                EnumMapper.statutSyncToDart(r.getStatutSynchronisation()),
                EnumMapper.statutValidationToDart(r.getStatutValidation()),
                r.getAvancementDuJour() != null ? r.getAvancementDuJour() : 0.0
        );
    }

    // ---------------- Photo ----------------

    public static PhotoDto toDto(Photo p) {
        return new PhotoDto(
                p.getId().toString(),
                p.getChantier().getId().toString(),
                p.getRapport() != null ? p.getRapport().getId().toString() : "",
                p.getTache() != null ? p.getTache().getId().toString() : null,
                p.getTache() != null ? p.getTache().getTitre() : null,
                p.getUrl(),
                p.getLatitude(),
                p.getLongitude(),
                p.getHorodatage(),
                // `annotations` est un @ElementCollection LAZY : passer la
                // collection Hibernate telle quelle ne fait que copier la
                // référence au proxy. Avec open-in-view=false, la session
                // est déjà fermée au moment où Jackson sérialise la réponse
                // -> LazyInitializationException ("no Session"). List.copyOf
                // force le chargement ici, pendant que la transaction du
                // service appelant est encore active.
                List.copyOf(p.getAnnotations())
        );
    }

    // ---------------- Depense ----------------

    public static DepenseDto toDto(Depense d) {
        return new DepenseDto(
                d.getId().toString(),
                d.getChantier().getId().toString(),
                d.getUtilisateur().getId().toString(),
                d.getCategorie(),
                d.getMontant().doubleValue(),
                d.getDate(),
                d.getJustificatif(),
                EnumMapper.statutDepenseToDart(d.getStatut())
        );
    }

    // ---------------- Alerte ----------------

    public static AlerteDto toDto(Alerte a) {
        return new AlerteDto(
                a.getId().toString(),
                a.getChantier().getId().toString(),
                a.getChantier().getNom(),
                a.getUtilisateur().getId().toString(),
                EnumMapper.typeAlerteToDart(a.getType()),
                a.getSeuil() != null ? a.getSeuil() : 0.0,
                a.getMessage(),
                a.getDateDeclenchement(),
                a.isLue()
        );
    }
}
