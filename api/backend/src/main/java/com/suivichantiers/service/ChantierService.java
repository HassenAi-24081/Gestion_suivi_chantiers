package com.suivichantiers.service;

import com.suivichantiers.dto.ChantierDto;
import com.suivichantiers.dto.ChantierIndicateursDto;
import com.suivichantiers.dto.ChantierRequest;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Depense;
import com.suivichantiers.model.Tache;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.ChantierStatut;
import com.suivichantiers.model.enums.StatutDepense;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.DepenseRepository;
import com.suivichantiers.repository.TacheRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.util.EnumMapper;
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

    public ChantierService(
            ChantierRepository chantierRepository,
            TacheRepository tacheRepository,
            DepenseRepository depenseRepository,
            UtilisateurRepository utilisateurRepository
    ) {
        this.chantierRepository = chantierRepository;
        this.tacheRepository = tacheRepository;
        this.depenseRepository = depenseRepository;
        this.utilisateurRepository = utilisateurRepository;
    }

    public List<ChantierDto> listerTous() {
        return chantierRepository.findAll().stream().map(DtoMapper::toDto).toList();
    }

    public ChantierDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    Chantier trouverEntite(Long id) {
        return chantierRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", id));
    }

    @Transactional
    public ChantierDto creer(ChantierRequest request) {
        Chantier c = new Chantier();
        appliquerRequest(c, request);
        return DtoMapper.toDto(chantierRepository.save(c));
    }

    @Transactional
    public ChantierDto mettreAJour(Long id, ChantierRequest request) {
        Chantier c = trouverEntite(id);
        appliquerRequest(c, request);
        return DtoMapper.toDto(chantierRepository.save(c));
    }

    @Transactional
    public void supprimer(Long id) {
        if (!chantierRepository.existsById(id)) {
            throw ResourceNotFoundException.of("Chantier", id);
        }
        chantierRepository.deleteById(id);
    }

    private void appliquerRequest(Chantier c, ChantierRequest request) {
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
        if (request.equipeIds() != null) {
            Set<Utilisateur> equipe = new HashSet<>();
            for (String uid : request.equipeIds()) {
                equipe.add(utilisateurRepository.findById(Long.valueOf(uid))
                        .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", uid)));
            }
            c.setEquipe(equipe);
        }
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

    /** Point d'entrée agrégé consommé par GET /api/chantiers/{id}/indicateurs. */
    public ChantierIndicateursDto calculerIndicateurs(Long chantierId) {
        Chantier chantier = trouverEntite(chantierId);
        LocalDateTime maintenant = LocalDateTime.now();
        double reel = avancementReel(chantierId);
        double theorique = avancementTheorique(chantierId, maintenant);
        double budgetRealise = budgetRealise(chantierId);
        double taux = tauxConsommationBudget(chantier);
        EnumMapper.Indicateur indicateur = indicateurSante(chantier, maintenant);

        return new ChantierIndicateursDto(
                chantierId.toString(),
                reel,
                theorique,
                budgetRealise,
                taux,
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
