package com.suivichantiers.service;

import com.suivichantiers.dto.RapportJournalierDto;
import com.suivichantiers.dto.RapportJournalierRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.RapportJournalier;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.model.enums.StatutSynchronisation;
import com.suivichantiers.model.enums.StatutValidationRapport;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.RapportJournalierRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Set;

/**
 * §12.5 / consigne de mise à jour : un rapport dont le statut de validation
 * est {@link StatutValidationRapport#VALIDE} (approuvé par le conducteur de
 * travaux) devient IMMUABLE — toute tentative de modification échoue avec
 * une erreur explicite, quel que soit l'appelant. C'est cette règle,
 * vérifiée ici côté service (donc impossible à contourner par un appel
 * direct à l'API), qui remplace/complète l'ancienne règle basée uniquement
 * sur `signe`. `idClientSync` permet de dédupliquer les envois de la file
 * de synchronisation offline-first (§10.1).
 *
 * Les rôles autorisés à créer/modifier le contenu d'un rapport (chef de
 * chantier essentiellement) sont contrôlés en amont par
 * {@code @PreAuthorize} sur RapportJournalierController ; ce service
 * applique en plus la règle "seul l'auteur — ou un rôle d'encadrement —
 * peut modifier tant que le rapport n'est pas approuvé".
 */
@Service
@Transactional(readOnly = true)
public class RapportJournalierService {

    /** Rôles autorisés à modifier/supprimer un rapport dont ils ne sont pas l'auteur. */
    private static final Set<RoleType> ROLES_ENCADREMENT =
            Set.of(RoleType.ADMIN_ENTREPRISE, RoleType.SUPER_ADMIN);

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
    public RapportJournalierDto creer(RapportJournalierRequest request, AuthenticatedUser auteur) {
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

        // Un utilisateur ne peut créer un rapport qu'en son propre nom, sauf
        // rôle d'encadrement (admin entreprise / super admin) agissant pour
        // le compte d'un chef de chantier (ex. saisie de correction).
        if (auteur != null && !auteur.estAuteur(utilisateur.getId())
                && !ROLES_ENCADREMENT.contains(auteur.getRole())) {
            throw new AccessDeniedException(
                    "Vous ne pouvez créer un rapport journalier qu'en votre propre nom.");
        }

        RapportJournalier r = new RapportJournalier();
        r.setChantier(chantier);
        r.setUtilisateur(utilisateur);
        r.setIdClientSync(request.idClientSync());
        appliquerRequest(r, request);
        r.setStatutSynchronisation(StatutSynchronisation.SYNCED);

        return DtoMapper.toDto(rapportRepository.save(r));
    }

    @Transactional
    public RapportJournalierDto mettreAJour(Long id, RapportJournalierRequest request, AuthenticatedUser demandeur) {
        RapportJournalier r = trouverEntite(id);

        verifierModifiable(r);
        verifierAutorisationEcriture(r, demandeur);

        appliquerRequest(r, request);
        return DtoMapper.toDto(rapportRepository.save(r));
    }

    /**
     * Transition de statut de validation, indépendante du contenu du
     * rapport — c'est la SEULE opération encore permise sur un rapport une
     * fois qu'il a été soumis, et elle est réservée (côté contrôleur) aux
     * porteurs de la permission RAPPORTS_VALIDER (conducteur de travaux,
     * admin entreprise, super admin — §Utilisateurs cibles/6.2).
     */
    @Transactional
    public RapportJournalierDto valider(Long id, StatutValidationRapport statut) {
        RapportJournalier r = trouverEntite(id);
        r.setStatutValidation(statut);
        return DtoMapper.toDto(rapportRepository.save(r));
    }

    @Transactional
    public void supprimer(Long id, AuthenticatedUser demandeur) {
        RapportJournalier r = trouverEntite(id);
        verifierModifiable(r);
        verifierAutorisationEcriture(r, demandeur);
        rapportRepository.delete(r);
    }

    /**
     * Un rapport ne peut être édité que tant qu'il n'a pas été approuvé.
     * Une fois VALIDE par le conducteur de travaux, il devient en lecture
     * seule pour tout le monde — cette règle remplace l'ancien verrou basé
     * uniquement sur la signature, qui empêchait à tort toute correction
     * avant validation (ex. rapport signé puis rejeté, à corriger).
     */
    private void verifierModifiable(RapportJournalier r) {
        if (r.getStatutValidation() == StatutValidationRapport.VALIDE) {
            throw new BadRequestException(
                    "Ce rapport a été approuvé par le conducteur de travaux et est désormais en lecture seule.");
        }
    }

    private void verifierAutorisationEcriture(RapportJournalier r, AuthenticatedUser demandeur) {
        if (demandeur == null) {
            return; // sécurité déjà garantie en amont par @PreAuthorize + filtre JWT
        }
        boolean estAuteur = demandeur.estAuteur(r.getUtilisateur().getId());
        boolean estEncadrement = ROLES_ENCADREMENT.contains(demandeur.getRole());
        if (!estAuteur && !estEncadrement) {
            throw new AccessDeniedException(
                    "Seul l'auteur du rapport (ou un administrateur de l'entreprise) peut le modifier.");
        }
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
