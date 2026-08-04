package com.suivichantiers.service;

import com.suivichantiers.dto.TacheDto;
import com.suivichantiers.dto.TacheRequest;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Tache;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.TachePriorite;
import com.suivichantiers.model.enums.TacheStatut;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.TacheRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.util.EnumMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

@Service
@Transactional(readOnly = true)
public class TacheService {

    private final TacheRepository tacheRepository;
    private final ChantierRepository chantierRepository;
    private final UtilisateurRepository utilisateurRepository;

    public TacheService(
            TacheRepository tacheRepository,
            ChantierRepository chantierRepository,
            UtilisateurRepository utilisateurRepository
    ) {
        this.tacheRepository = tacheRepository;
        this.chantierRepository = chantierRepository;
        this.utilisateurRepository = utilisateurRepository;
    }

    public List<TacheDto> listerParChantier(Long chantierId) {
        return tacheRepository.findByChantier_IdOrderByDateDebutAsc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public TacheDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    Tache trouverEntite(Long id) {
        return tacheRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Tâche", id));
    }

    @Transactional
    public TacheDto creer(TacheRequest request) {
        Tache t = new Tache();
        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        t.setChantier(chantier);
        appliquerRequest(t, request);
        return DtoMapper.toDto(tacheRepository.save(t));
    }

    @Transactional
    public TacheDto mettreAJour(Long id, TacheRequest request) {
        Tache t = trouverEntite(id);
        appliquerRequest(t, request);
        return DtoMapper.toDto(tacheRepository.save(t));
    }

    @Transactional
    public void supprimer(Long id) {
        if (!tacheRepository.existsById(id)) {
            throw ResourceNotFoundException.of("Tâche", id);
        }
        tacheRepository.deleteById(id);
    }

    private void appliquerRequest(Tache t, TacheRequest request) {
        t.setTitre(request.titre());
        t.setDescription(request.description());
        t.setDateDebut(request.dateDebut());
        t.setDateFin(request.dateFin());
        if (request.avancement() != null) {
            t.setAvancement(request.avancement());
        }
        t.setStatut(request.statut() != null
                ? EnumMapper.tacheStatutFromDart(request.statut())
                : (t.getStatut() != null ? t.getStatut() : TacheStatut.A_FAIRE));
        t.setPriorite(request.priorite() != null
                ? EnumMapper.tachePrioriteFromDart(request.priorite())
                : (t.getPriorite() != null ? t.getPriorite() : TachePriorite.NORMALE));

        if (request.responsableId() != null) {
            Utilisateur responsable = utilisateurRepository.findById(Long.valueOf(request.responsableId()))
                    .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", request.responsableId()));
            t.setResponsable(responsable);
        }

        if (request.dependances() != null) {
            Set<Tache> deps = new HashSet<>();
            for (String depId : request.dependances()) {
                deps.add(tacheRepository.findById(Long.valueOf(depId))
                        .orElseThrow(() -> ResourceNotFoundException.of("Tâche (dépendance)", depId)));
            }
            t.setDependances(deps);
        }
    }
}
