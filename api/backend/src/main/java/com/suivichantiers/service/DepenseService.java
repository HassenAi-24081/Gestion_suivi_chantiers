package com.suivichantiers.service;

import com.suivichantiers.dto.DepenseDto;
import com.suivichantiers.dto.DepenseRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Depense;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.StatutDepense;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.DepenseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;
import com.suivichantiers.util.EnumMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Isolation multi-entreprise : une dépense n'a pas de lien direct vers
 * Entreprise ; son périmètre est toujours dérivé de son Chantier de
 * rattachement (voir security.EntrepriseGuard#verifierChantier).
 */
@Service
@Transactional(readOnly = true)
public class DepenseService {

    private final DepenseRepository depenseRepository;
    private final ChantierRepository chantierRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final EntrepriseGuard entrepriseGuard;

    public DepenseService(
            DepenseRepository depenseRepository,
            ChantierRepository chantierRepository,
            UtilisateurRepository utilisateurRepository,
            EntrepriseGuard entrepriseGuard
    ) {
        this.depenseRepository = depenseRepository;
        this.chantierRepository = chantierRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.entrepriseGuard = entrepriseGuard;
    }

    public List<DepenseDto> listerParChantier(Long chantierId, AuthenticatedUser utilisateur) {
        entrepriseGuard.verifierChantier(trouverChantier(chantierId), utilisateur);
        return depenseRepository.findByChantier_IdOrderByDateDesc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public DepenseDto obtenirParId(Long id, AuthenticatedUser utilisateur) {
        return DtoMapper.toDto(trouverEntiteVerifiee(id, utilisateur));
    }

    Depense trouverEntite(Long id) {
        return depenseRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Dépense", id));
    }

    Depense trouverEntiteVerifiee(Long id, AuthenticatedUser utilisateur) {
        Depense d = trouverEntite(id);
        entrepriseGuard.verifierChantier(d.getChantier(), utilisateur);
        return d;
    }

    private Chantier trouverChantier(Long chantierId) {
        return chantierRepository.findById(chantierId)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", chantierId));
    }

    /** §12.3 — Répartition par catégorie, dépenses VALIDEE uniquement. */
    public Map<String, Double> repartitionParCategorie(Long chantierId, AuthenticatedUser utilisateur) {
        entrepriseGuard.verifierChantier(trouverChantier(chantierId), utilisateur);
        Map<String, Double> repartition = new LinkedHashMap<>();
        for (Depense d : depenseRepository.findByChantier_IdAndStatut(chantierId, StatutDepense.VALIDEE)) {
            repartition.merge(d.getCategorie(), d.getMontant().doubleValue(), Double::sum);
        }
        return repartition;
    }

    @Transactional
    public DepenseDto creer(DepenseRequest request, AuthenticatedUser utilisateur) {
        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        entrepriseGuard.verifierChantier(chantier, utilisateur);

        Utilisateur declarant = utilisateurRepository.findById(Long.valueOf(request.utilisateurId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", request.utilisateurId()));
        verifierMemeEntreprise(declarant, chantier, request.utilisateurId());

        Depense d = new Depense();
        d.setChantier(chantier);
        d.setUtilisateur(declarant);
        appliquerRequest(d, request);

        return DtoMapper.toDto(depenseRepository.save(d));
    }

    @Transactional
    public DepenseDto mettreAJour(Long id, DepenseRequest request, AuthenticatedUser utilisateur) {
        Depense d = trouverEntiteVerifiee(id, utilisateur);
        appliquerRequest(d, request);
        return DtoMapper.toDto(depenseRepository.save(d));
    }

    @Transactional
    public void supprimer(Long id, AuthenticatedUser utilisateur) {
        Depense d = trouverEntiteVerifiee(id, utilisateur);
        depenseRepository.delete(d);
    }

    private void appliquerRequest(Depense d, DepenseRequest request) {
        d.setCategorie(request.categorie());
        d.setMontant(BigDecimal.valueOf(request.montant()));
        d.setDate(request.date());
        d.setJustificatif(request.justificatif());
        d.setStatut(request.statut() != null
                ? EnumMapper.statutDepenseFromDart(request.statut())
                : (d.getStatut() != null ? d.getStatut() : StatutDepense.EN_ATTENTE));
    }

    private void verifierMemeEntreprise(Utilisateur u, Chantier chantier, String refId) {
        Long entrepriseChantier = chantier.getEntreprise() != null ? chantier.getEntreprise().getId() : null;
        Long entrepriseUtilisateur = u.getEntreprise() != null ? u.getEntreprise().getId() : null;
        if (entrepriseChantier == null || !entrepriseChantier.equals(entrepriseUtilisateur)) {
            throw new BadRequestException(
                    "L'utilisateur " + refId + " n'appartient pas à l'entreprise de ce chantier.");
        }
    }
}
