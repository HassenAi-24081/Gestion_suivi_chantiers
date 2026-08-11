package com.suivichantiers.service;

import com.suivichantiers.dto.EntrepriseDto;
import com.suivichantiers.dto.EntrepriseRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.StatutValidationEntreprise;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Inscription et validation des entreprises. La validation du document
 * justificatif (statutValidation) est réservée au Super Admin, via
 * AdminEntrepriseController.
 */
@Service
@Transactional(readOnly = true)
public class EntrepriseService {

    private final EntrepriseRepository entrepriseRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final EntrepriseGuard entrepriseGuard;

    public EntrepriseService(EntrepriseRepository entrepriseRepository, UtilisateurRepository utilisateurRepository,
                              EntrepriseGuard entrepriseGuard) {
        this.entrepriseRepository = entrepriseRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.entrepriseGuard = entrepriseGuard;
    }

    /** Réservé au Super Admin / porteurs de ENTREPRISES_GERER-VALIDER (voir @PreAuthorize du contrôleur). */
    public List<EntrepriseDto> lister() {
        return entrepriseRepository.findAll().stream().map(DtoMapper::toDto).toList();
    }

    public List<EntrepriseDto> listerParStatut(StatutValidationEntreprise statut) {
        return entrepriseRepository.findByStatutValidation(statut).stream().map(DtoMapper::toDto).toList();
    }

    /**
     * Consultation d'une entreprise : réservée à la gestion plateforme
     * (Super Admin / ENTREPRISES_GERER / ENTREPRISES_VALIDER) OU à tout
     * utilisateur consultant les informations de base de SA PROPRE
     * entreprise ("User Profile" — nom, email, adresse, téléphone). Un
     * Admin Entreprise (ou tout autre rôle) ne peut jamais consulter une
     * entreprise autre que la sienne par ce biais.
     */
    public EntrepriseDto obtenirParId(Long id, AuthenticatedUser demandeur) {
        Entreprise e = trouverEntite(id);
        boolean accesPlateforme = demandeur != null && (
                entrepriseGuard.estSuperAdmin(demandeur)
                        || demandeur.has(com.suivichantiers.model.enums.Permission.ENTREPRISES_GERER)
                        || demandeur.has(com.suivichantiers.model.enums.Permission.ENTREPRISES_VALIDER));
        boolean accesPropreEntreprise = demandeur != null
                && id.equals(demandeur.getEntrepriseId());
        if (!accesPlateforme && !accesPropreEntreprise) {
            throw new AccessDeniedException("Vous ne pouvez consulter que votre propre entreprise.");
        }
        return DtoMapper.toDto(e);
    }

    Entreprise trouverEntite(Long id) {
        return entrepriseRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", id));
    }

    @Transactional
    public EntrepriseDto creer(EntrepriseRequest request) {
        Entreprise e = new Entreprise();
        e.setNom(request.nom());
        e.setAdresse(request.adresse());
        e.setTelephone(request.telephone());
        e.setEmail(request.email());
        e.setDocumentJustificatifUrl(request.documentJustificatifUrl());
        e.setDocumentJustificatifNom(request.documentJustificatifNom());
        e.setStatutValidation(StatutValidationEntreprise.EN_ATTENTE);
        return DtoMapper.toDto(entrepriseRepository.save(e));
    }

    /** Réservé au Super Admin (voir AdminEntrepriseController). */
    @Transactional
    public EntrepriseDto valider(Long id, Long superAdminId) {
        Entreprise e = trouverEntite(id);
        Utilisateur superAdmin = utilisateurRepository.findById(superAdminId)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", superAdminId));
        e.setStatutValidation(StatutValidationEntreprise.VALIDEE);
        e.setValidePar(superAdmin);
        e.setDateValidation(LocalDateTime.now());
        e.setMotifRejet(null);
        return DtoMapper.toDto(entrepriseRepository.save(e));
    }

    /** Réservé au Super Admin (voir AdminEntrepriseController). */
    @Transactional
    public EntrepriseDto rejeter(Long id, Long superAdminId, String motif) {
        if (motif == null || motif.isBlank()) {
            throw new BadRequestException("Le motif de rejet est obligatoire");
        }
        Entreprise e = trouverEntite(id);
        Utilisateur superAdmin = utilisateurRepository.findById(superAdminId)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", superAdminId));
        e.setStatutValidation(StatutValidationEntreprise.REJETEE);
        e.setValidePar(superAdmin);
        e.setDateValidation(LocalDateTime.now());
        e.setMotifRejet(motif);
        return DtoMapper.toDto(entrepriseRepository.save(e));
    }
}
