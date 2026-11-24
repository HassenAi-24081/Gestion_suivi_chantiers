package com.suivichantiers.service;

import com.suivichantiers.dto.ChantierDto;
import com.suivichantiers.dto.ChantierIndicateursDto;
import com.suivichantiers.dto.ChantierRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Depense;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Tache;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.ChantierStatut;
import com.suivichantiers.model.enums.Permission;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.model.enums.StatutDepense;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.DepenseRepository;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.TacheRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;
import com.suivichantiers.util.EnumMapper;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * CRUD des chantiers + règles de gestion (§12.1-12.3), portage serveur de
 * frontend/lib/logic/regles_metier.dart. L'avancement réel/théorique et le
 * budget consommé ne sont jamais stockés : ils sont recalculés à la volée
 * à partir des tâches et dépenses rattachées, pour rester la source de
 * vérité unique (même principe que côté mobile).
 */
@Service
@Transactional(readOnly = true)
public class ChantierService {

    private final ChantierRepository chantierRepository;
    private final TacheRepository tacheRepository;
    private final DepenseRepository depenseRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final EntrepriseRepository entrepriseRepository;
    private final EntrepriseGuard entrepriseGuard;

    public ChantierService(
            ChantierRepository chantierRepository,
            TacheRepository tacheRepository,
            DepenseRepository depenseRepository,
            UtilisateurRepository utilisateurRepository,
            EntrepriseRepository entrepriseRepository,
            EntrepriseGuard entrepriseGuard
    ) {
        this.chantierRepository = chantierRepository;
        this.tacheRepository = tacheRepository;
        this.depenseRepository = depenseRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.entrepriseRepository = entrepriseRepository;
        this.entrepriseGuard = entrepriseGuard;
    }

    /**
     * Isolation multi-entreprise : le Super Admin voit tous les chantiers
     * (gestion plateforme) ; tout autre utilisateur ne voit que les
     * chantiers de sa propre entreprise.
     */
    public List<ChantierDto> listerTous(AuthenticatedUser utilisateur) {
        List<Chantier> chantiers = entrepriseGuard.estSuperAdmin(utilisateur)
                ? chantierRepository.findAll()
                : chantierRepository.findByEntreprise_Id(utilisateur.getEntrepriseId());
        // Au-delà du cloisonnement par entreprise déjà appliqué ci-dessus,
        // un utilisateur qui n'est ni Super Admin ni Admin Entreprise ne
        // doit voir que les chantiers auxquels il est réellement rattaché
        // (voir estAffecteAuChantier) — même règle appliquée à l'accès par
        // id dans trouverEntiteVerifiee (GET /{id}, indicateurs, etc.).
        if (utilisateur != null
                && utilisateur.getRole() != RoleType.SUPER_ADMIN
                && utilisateur.getRole() != RoleType.ADMIN_ENTREPRISE) {
            chantiers = chantiers.stream()
                    .filter(c -> estAffecteAuChantier(c, utilisateur))
                    .toList();
        }
        return chantiers.stream().map(DtoMapper::toDto).toList();
    }

    /**
     * Détermine si un chantier est visible pour un utilisateur non-admin :
     * - CONDUCTEUR : uniquement le chantier dont il est le conducteur
     *   attitré (Chantier#conducteur, champ unique et obligatoire) ;
     * - CHEF_CHANTIER / INGENIEUR / CLIENT (et tout autre rôle métier) :
     *   uniquement les chantiers auxquels il a été explicitement affecté
     *   via la table chantier_affectation (Chantier#equipe). Sans cette
     *   vérification, ces rôles voyaient tous les chantiers de leur
     *   entreprise, y compris ceux qui ne leur sont pas attribués — en
     *   particulier un CLIENT pouvait consulter les chantiers d'autres
     *   clients de la même entreprise.
     */
    private boolean estAffecteAuChantier(Chantier c, AuthenticatedUser utilisateur) {
        if (utilisateur.getRole() == RoleType.CONDUCTEUR) {
            return c.getConducteur() != null && utilisateur.estAuteur(c.getConducteur().getId());
        }
        return c.getEquipe() != null && c.getEquipe().stream()
                .anyMatch(membre -> utilisateur.estAuteur(membre.getId()));
    }

    public ChantierDto obtenirParId(Long id, AuthenticatedUser utilisateur) {
        return DtoMapper.toDto(trouverEntiteVerifiee(id, utilisateur));
    }

    Chantier trouverEntite(Long id) {
        return chantierRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", id));
    }

    /**
     * Point d'entrée utilisé par les autres services (Tache, Depense,
     * Photo, RapportJournalier, Alerte) : récupère le chantier ET vérifie
     * au passage qu'il appartient bien à l'entreprise de l'appelant —
     * cette vérification est appliquée côté serveur, donc impossible à
     * contourner par un appel direct à l'API.
     */
    Chantier trouverEntiteVerifiee(Long id, AuthenticatedUser utilisateur) {
        Chantier c = trouverEntite(id);
        entrepriseGuard.verifierChantier(c, utilisateur);
        // Même règle que listerTous : un utilisateur qui n'est ni Super
        // Admin ni Admin Entreprise n'accède (consultation, indicateurs,
        // mise à jour, suppression...) qu'aux chantiers qui lui sont
        // attribués (conducteur ou membre de l'équipe), même par id
        // deviné/énuméré manuellement — sans quoi un Chef de chantier, un
        // Ingénieur ou un Client pouvait consulter n'importe quel chantier
        // de son entreprise en tapant directement son id dans l'URL.
        if (utilisateur != null
                && utilisateur.getRole() != RoleType.SUPER_ADMIN
                && utilisateur.getRole() != RoleType.ADMIN_ENTREPRISE
                && !estAffecteAuChantier(c, utilisateur)) {
            throw ResourceNotFoundException.of("Chantier", id);
        }
        return c;
    }

    @Transactional
    public ChantierDto creer(ChantierRequest request, AuthenticatedUser utilisateur) {
        Chantier c = new Chantier();
        c.setEntreprise(resoudreEntrepriseCreation(request, utilisateur));
        appliquerRequest(c, request, utilisateur);
        return DtoMapper.toDto(chantierRepository.save(c));
    }

    @Transactional
    public ChantierDto mettreAJour(Long id, ChantierRequest request, AuthenticatedUser utilisateur) {
        Chantier c = trouverEntiteVerifiee(id, utilisateur);
        // L'entreprise propriétaire n'est jamais modifiable via cette route
        // (un chantier ne peut pas "changer d'entreprise" en cours de
        // route) : seul son contenu est mis à jour.
        appliquerRequest(c, request, utilisateur);
        return DtoMapper.toDto(chantierRepository.save(c));
    }

    @Transactional
    public void supprimer(Long id, AuthenticatedUser utilisateur) {
        Chantier c = trouverEntiteVerifiee(id, utilisateur);
        chantierRepository.delete(c);
    }

    /**
     * Détermine l'entreprise propriétaire d'un nouveau chantier : toujours
     * celle de l'utilisateur qui le crée, sauf pour le Super Admin (qui
     * n'appartient à aucune entreprise) où elle doit être fournie
     * explicitement dans la requête. Le champ `entrepriseId` de la requête
     * est ignoré pour tout autre rôle — on ne fait jamais confiance à une
     * valeur fournie par le client pour déterminer un périmètre de
     * sécurité.
     */
    private Entreprise resoudreEntrepriseCreation(ChantierRequest request, AuthenticatedUser utilisateur) {
        if (entrepriseGuard.estSuperAdmin(utilisateur)) {
            if (request.entrepriseId() == null || request.entrepriseId().isBlank()) {
                throw new BadRequestException(
                        "entrepriseId est obligatoire pour un Super Admin créant un chantier.");
            }
            return entrepriseRepository.findById(Long.valueOf(request.entrepriseId()))
                    .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", request.entrepriseId()));
        }
        if (utilisateur == null || utilisateur.getEntrepriseId() == null) {
            throw new AccessDeniedException("Aucune entreprise de rattachement pour cet utilisateur.");
        }
        return entrepriseRepository.findById(utilisateur.getEntrepriseId())
                .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", utilisateur.getEntrepriseId()));
    }

    private void appliquerRequest(Chantier c, ChantierRequest request, AuthenticatedUser utilisateur) {
        c.setNom(request.nom());
        c.setDescription(request.description());
        c.setAdresse(request.adresse());
        c.setLatitude(request.latitude());
        c.setLongitude(request.longitude());
        c.setDateDebut(request.dateDebut());
        c.setDateFin(request.dateFin());
        c.setBudget(BigDecimal.valueOf(request.budget()));
        if (request.statut() != null) {
            c.setStatut(EnumMapper.chantierStatutFromDart(request.statut()));
        } else if (c.getStatut() == null) {
            c.setStatut(ChantierStatut.PLANIFIE);
        }
        if (request.seuilAlerteBudget() != null) {
            c.setSeuilAlerteBudget(request.seuilAlerteBudget());
        }
        if (request.toleranceRetard() != null) {
            c.setToleranceRetard(request.toleranceRetard());
        }
        c.setConducteur(resoudreConducteur(request.conducteurId(), c.getEntreprise()));
        if (request.equipeIds() != null) {
            Set<Utilisateur> equipe = new HashSet<>();
            for (String uid : request.equipeIds()) {
                Utilisateur membre = utilisateurRepository.findById(Long.valueOf(uid))
                        .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", uid));
                // Un chantier ne peut être affecté qu'à des utilisateurs de
                // sa propre entreprise — empêche de faire fuiter la
                // visibilité d'un chantier vers une autre entreprise en y
                // affectant un de ses membres.
                if (c.getEntreprise() != null
                        && (membre.getEntreprise() == null
                            || !membre.getEntreprise().getId().equals(c.getEntreprise().getId()))) {
                    throw new BadRequestException(
                            "L'utilisateur " + uid + " n'appartient pas à l'entreprise de ce chantier.");
                }
                equipe.add(membre);
            }
            c.setEquipe(equipe);
        }
    }

    /**
     * Résout et valide le conducteur de travaux d'un chantier (champ
     * obligatoire, voir Chantier#conducteur / ChantierRequest#conducteurId).
     * Un chantier ne peut avoir pour conducteur qu'un utilisateur de rôle
     * CONDUCTEUR appartenant à sa propre entreprise — même logique de
     * cloisonnement que pour l'équipe (voir appliquerRequest ci-dessous).
     */
    private Utilisateur resoudreConducteur(String conducteurId, Entreprise entreprise) {
        Utilisateur conducteur = utilisateurRepository.findById(Long.valueOf(conducteurId))
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", conducteurId));
        if (conducteur.getRole() == null || conducteur.getRole().getNom() != RoleType.CONDUCTEUR) {
            throw new BadRequestException(
                    "L'utilisateur " + conducteurId + " n'a pas le rôle Conducteur de travaux.");
        }
        if (entreprise != null
                && (conducteur.getEntreprise() == null
                    || !conducteur.getEntreprise().getId().equals(entreprise.getId()))) {
            throw new BadRequestException(
                    "Le conducteur de travaux doit appartenir à l'entreprise de ce chantier.");
        }
        return conducteur;
    }

    // ---------------- Règles de gestion (§12) ----------------

    /** §12.1 — Avancement théorique d'une tâche : prorata du temps écoulé. */
    public static double avancementTheoriqueTache(Tache t, LocalDateTime maintenant) {
        LocalDateTime now = maintenant != null ? maintenant : LocalDateTime.now();
        LocalDateTime debut = t.getDateDebut().atStartOfDay();
        LocalDateTime fin = t.getDateFin().atStartOfDay();
        long dureeTotaleHeures = ChronoUnit.HOURS.between(debut, fin);
        if (dureeTotaleHeures <= 0) return 100.0;
        if (now.isBefore(debut)) return 0.0;
        if (now.isAfter(fin)) return 100.0;
        long ecouleHeures = ChronoUnit.HOURS.between(debut, now);
        double pct = (ecouleHeures / (double) dureeTotaleHeures) * 100.0;
        return Math.min(100.0, Math.max(0.0, pct));
    }

    /** §12.2 — Une tâche est en retard si l'écart dépasse la tolérance du chantier. */
    public static boolean tacheEnRetard(Tache t, Chantier chantier, LocalDateTime maintenant) {
        double theorique = avancementTheoriqueTache(t, maintenant);
        return (theorique - t.getAvancement()) > chantier.getToleranceRetard();
    }

    /** §12.1 — Avancement réel du chantier : moyenne pondérée par durée des tâches. */
    public double avancementReel(Long chantierId) {
        List<Tache> taches = tacheRepository.findByChantier_IdOrderByDateDebutAsc(chantierId);
        return moyennePondereeParDuree(taches, Tache::getAvancement);
    }

    public double avancementTheorique(Long chantierId, LocalDateTime maintenant) {
        List<Tache> taches = tacheRepository.findByChantier_IdOrderByDateDebutAsc(chantierId);
        return moyennePondereeParDuree(taches, t -> avancementTheoriqueTache(t, maintenant));
    }

    private double moyennePondereeParDuree(List<Tache> taches, java.util.function.ToDoubleFunction<Tache> valeur) {
        if (taches.isEmpty()) return 0.0;
        double poidsTotal = 0;
        double somme = 0;
        for (Tache t : taches) {
            long dureeJours = Math.max(1, ChronoUnit.DAYS.between(t.getDateDebut(), t.getDateFin()));
            poidsTotal += dureeJours;
            somme += valeur.applyAsDouble(t) * dureeJours;
        }
        return poidsTotal == 0 ? 0.0 : somme / poidsTotal;
    }

    /** §12.3 — Budget consommé = somme des dépenses VALIDEE du chantier. */
    public double budgetRealise(Long chantierId) {
        return depenseRepository.findByChantier_IdAndStatut(chantierId, StatutDepense.VALIDEE)
                .stream()
                .map(Depense::getMontant)
                .mapToDouble(BigDecimal::doubleValue)
                .sum();
    }

    public double tauxConsommationBudget(Chantier chantier) {
        double budget = chantier.getBudget().doubleValue();
        if (budget <= 0) return 0.0;
        return budgetRealise(chantier.getId()) / budget;
    }

    /** §12.2 + §12.3 — Indicateur de santé combiné (vert/orange/rouge). */
    public EnumMapper.Indicateur indicateurSante(Chantier chantier, LocalDateTime maintenant) {
        double avancementReel = avancementReel(chantier.getId());
        double avancementTheorique = avancementTheorique(chantier.getId(), maintenant);
        double ecartAvancement = avancementTheorique - avancementReel;
        double tauxBudget = tauxConsommationBudget(chantier);

        boolean retardCritique = ecartAvancement > chantier.getToleranceRetard() * 2;
        boolean budgetDepasse = tauxBudget > 1.0;
        if (retardCritique || budgetDepasse) return EnumMapper.Indicateur.CRITIQUE;

        boolean retardVigilance = ecartAvancement > chantier.getToleranceRetard();
        boolean budgetVigilance = tauxBudget > chantier.getSeuilAlerteBudget();
        if (retardVigilance || budgetVigilance) return EnumMapper.Indicateur.VIGILANCE;

        return EnumMapper.Indicateur.OK;
    }

    /**
     * Point d'entrée agrégé consommé par GET /api/chantiers/{id}/indicateurs.
     * budgetRealise/tauxConsommationBudget ne sont inclus dans la réponse
     * que si l'appelant a Permission#BUDGET_CONSULTER (Admin Entreprise /
     * Conducteur) — voir la Javadoc de ChantierIndicateursDto. Le calcul
     * interne de indicateurSante utilise toujours le budget réel : seule
     * l'exposition des montants dans la réponse est conditionnée.
     */
    public ChantierIndicateursDto calculerIndicateurs(Long chantierId, AuthenticatedUser utilisateur) {
        Chantier chantier = trouverEntiteVerifiee(chantierId, utilisateur);
        LocalDateTime maintenant = LocalDateTime.now();
        double reel = avancementReel(chantierId);
        double theorique = avancementTheorique(chantierId, maintenant);
        double budgetRealise = budgetRealise(chantierId);
        double taux = tauxConsommationBudget(chantier);
        EnumMapper.Indicateur indicateur = indicateurSante(chantier, maintenant);
        boolean peutVoirBudget = utilisateur != null && utilisateur.has(Permission.BUDGET_CONSULTER);

        return new ChantierIndicateursDto(
                chantierId.toString(),
                reel,
                theorique,
                peutVoirBudget ? budgetRealise : null,
                peutVoirBudget ? taux : null,
                EnumMapper.indicateurToDart(indicateur),
                courbePlanifiee(chantier),
                courbeReelle(chantierId, chantier)
        );
    }

    /**
     * Courbe en S planifiée : progression théorique linéaire jour par jour
     * entre le début et la fin du chantier, sur 12 points (échantillonnage
     * régulier), cohérent avec MockData.courbePlanifiee côté mobile.
     */
    private List<Double> courbePlanifiee(Chantier chantier) {
        int points = 12;
        List<Double> courbe = new java.util.ArrayList<>();
        LocalDate debut = chantier.getDateDebut();
        LocalDate fin = chantier.getDateFin();
        long dureeJours = Math.max(1, ChronoUnit.DAYS.between(debut, fin));
        for (int i = 0; i < points; i++) {
            long jour = Math.round(dureeJours * (i / (double) (points - 1)));
            LocalDateTime instant = debut.plusDays(jour).atStartOfDay();
            List<Tache> taches = tacheRepository.findByChantier_IdOrderByDateDebutAsc(chantier.getId());
            courbe.add(round1(moyennePondereeParDuree(taches, t -> avancementTheoriqueTache(t, instant))));
        }
        return courbe;
    }

    /** Courbe en S réelle : avancement réel actuel répété (dernier point connu). */
    private List<Double> courbeReelle(Long chantierId, Chantier chantier) {
        double reel = avancementReel(chantierId);
        List<Double> courbe = new java.util.ArrayList<>();
        int points = 9;
        for (int i = 0; i < points; i++) {
            courbe.add(round1(reel * (i / (double) (points - 1))));
        }
        return courbe;
    }

    private double round1(double v) {
        return Math.round(v * 10.0) / 10.0;
    }
}
