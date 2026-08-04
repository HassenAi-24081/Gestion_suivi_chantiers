package com.suivichantiers.service;

import com.suivichantiers.dto.RapportJournalierDto;
import com.suivichantiers.dto.RapportJournalierRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.RapportJournalier;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.StatutSynchronisation;
import com.suivichantiers.model.enums.StatutValidationRapport;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.RapportJournalierRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * §12.5 : un rapport signé (`signe = true`) est immuable côté service —
 * toute tentative de modification échoue avec une erreur explicite ; seule
 * la validation (statutValidation) peut évoluer via {@link #valider}.
 * `idClientSync` permet de dédupliquer les envois de la file de
 * synchronisation offline-first (§10.1) : un ré-envoi identique renvoie le
 * rapport déjà enregistré plutôt que d'en créer un doublon.
 */
@Service
@Transactional(readOnly = true)
public class RapportJournalierService {

    private final RapportJournalierRepository rapportRepository;
    private final ChantierRepository chantierRepository;
    private final UtilisateurRepository utilisateurRepository;

    public RapportJournalierService(
            RapportJournalierRepository rapportRepository,
            ChantierRepository chantierRepository,
            UtilisateurRepository utilisateurRepository
    ) {
        this.rapportRepository = rapportRepository;
        this.chantierRepository = chantierRepository;
        this.utilisateurRepository = utilisateurRepository;
    }

    public List<RapportJournalierDto> listerParChantier(Long chantierId) {
        return rapportRepository.findByChantier_IdOrderByDateDesc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public RapportJournalierDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    Long trouverIdEntite(Long id) {
        return trouverEntite(id).getId();
    }

    RapportJournalier trouverEntite(Long id) {
        return rapportRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Rapport journalier", id));
    }

    @Transactional
    public RapportJournalierDto creer(RapportJournalierRequest request) {
        if (request.idClientSync() != null) {
            var existant = rapportRepository.findByIdClientSync(request.idClientSync());
            if (existant.isPresent()) {
                return DtoMapper.toDto(existant.get());
            }
        }

        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        Utilisateur utilisateur = utilisateurRepository.findById(Long.valueOf(request.utilisateurId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", request.utilisateurId()));

        RapportJournalier r = new RapportJournalier();
        r.setChantier(chantier);
        r.setUtilisateur(utilisateur);
        r.setIdClientSync(request.idClientSync());
        appliquerRequest(r, request);
        r.setStatutSynchronisation(StatutSynchronisation.SYNCED);

        return DtoMapper.toDto(rapportRepository.save(r));
    }

    @Transactional
    public RapportJournalierDto mettreAJour(Long id, RapportJournalierRequest request) {
        RapportJournalier r = trouverEntite(id);
        if (r.isSigne()) {
            throw new BadRequestException("Ce rapport est signé et ne peut plus être modifié (§12.5) — utilisez un avenant.");
        }
        appliquerRequest(r, request);
        return DtoMapper.toDto(rapportRepository.save(r));
    }

    /** Transition de statut de validation, indépendante du contenu du rapport. */
    @Transactional
    public RapportJournalierDto valider(Long id, StatutValidationRapport statut) {
        RapportJournalier r = trouverEntite(id);
        r.setStatutValidation(statut);
        return DtoMapper.toDto(rapportRepository.save(r));
    }

    @Transactional
    public void supprimer(Long id) {
        RapportJournalier r = trouverEntite(id);
        if (r.isSigne()) {
            throw new BadRequestException("Ce rapport est signé et ne peut pas être supprimé (§12.5).");
        }
        rapportRepository.delete(r);
    }

    private void appliquerRequest(RapportJournalier r, RapportJournalierRequest request) {
        r.setDate(request.date());
        r.setMeteo(request.meteo());
        r.setEffectif(request.effectif());
        r.setIncidents(request.incidents());
        r.setObservations(request.observations());
        if (request.avancementDuJour() != null) {
            r.setAvancementDuJour(request.avancementDuJour());
        }
        if (request.signe() != null) {
            r.setSigne(request.signe());
            if (request.signe() && r.getStatutValidation() == StatutValidationRapport.BROUILLON) {
                r.setStatutValidation(StatutValidationRapport.EN_ATTENTE_VALIDATION);
            }
        }
    }
}
