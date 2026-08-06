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

    public EntrepriseService(EntrepriseRepository entrepriseRepository, UtilisateurRepository utilisateurRepository) {
        this.entrepriseRepository = entrepriseRepository;
        this.utilisateurRepository = utilisateurRepository;
    }

    public List<EntrepriseDto> lister() {
        return entrepriseRepository.findAll().stream().map(DtoMapper::toDto).toList();
    }

    public List<EntrepriseDto> listerParStatut(StatutValidationEntreprise statut) {
        return entrepriseRepository.findByStatutValidation(statut).stream().map(DtoMapper::toDto).toList();
    }

    public EntrepriseDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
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
