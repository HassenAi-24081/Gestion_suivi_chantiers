package com.suivichantiers.service;

import com.suivichantiers.dto.DepenseDto;
import com.suivichantiers.dto.DepenseRequest;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Depense;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.StatutDepense;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.DepenseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.util.EnumMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
@Transactional(readOnly = true)
public class DepenseService {

    private final DepenseRepository depenseRepository;
    private final ChantierRepository chantierRepository;
    private final UtilisateurRepository utilisateurRepository;

    public DepenseService(
            DepenseRepository depenseRepository,
            ChantierRepository chantierRepository,
            UtilisateurRepository utilisateurRepository
    ) {
        this.depenseRepository = depenseRepository;
        this.chantierRepository = chantierRepository;
        this.utilisateurRepository = utilisateurRepository;
    }

    public List<DepenseDto> listerParChantier(Long chantierId) {
        return depenseRepository.findByChantier_IdOrderByDateDesc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public DepenseDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    Depense trouverEntite(Long id) {
        return depenseRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Dépense", id));
    }

    /** §12.3 — Répartition par catégorie, dépenses VALIDEE uniquement. */
    public Map<String, Double> repartitionParCategorie(Long chantierId) {
        Map<String, Double> repartition = new LinkedHashMap<>();
        for (Depense d : depenseRepository.findByChantier_IdAndStatut(chantierId, StatutDepense.VALIDEE)) {
            repartition.merge(d.getCategorie(), d.getMontant().doubleValue(), Double::sum);
        }
        return repartition;
    }

    @Transactional
    public DepenseDto creer(DepenseRequest request) {
        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        Utilisateur utilisateur = utilisateurRepository.findById(Long.valueOf(request.utilisateurId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", request.utilisateurId()));

        Depense d = new Depense();
        d.setChantier(chantier);
        d.setUtilisateur(utilisateur);
        appliquerRequest(d, request);

        return DtoMapper.toDto(depenseRepository.save(d));
    }

    @Transactional
    public DepenseDto mettreAJour(Long id, DepenseRequest request) {
        Depense d = trouverEntite(id);
        appliquerRequest(d, request);
        return DtoMapper.toDto(depenseRepository.save(d));
    }

    @Transactional
    public void supprimer(Long id) {
        if (!depenseRepository.existsById(id)) {
            throw ResourceNotFoundException.of("Dépense", id);
        }
        depenseRepository.deleteById(id);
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
}
