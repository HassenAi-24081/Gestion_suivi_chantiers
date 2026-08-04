package com.suivichantiers.service;

import com.suivichantiers.dto.PhotoDto;
import com.suivichantiers.dto.PhotoRequest;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Photo;
import com.suivichantiers.model.RapportJournalier;
import com.suivichantiers.model.Tache;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.PhotoRepository;
import com.suivichantiers.repository.RapportJournalierRepository;
import com.suivichantiers.repository.TacheRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
public class PhotoService {

    private final PhotoRepository photoRepository;
    private final ChantierRepository chantierRepository;
    private final RapportJournalierRepository rapportRepository;
    private final TacheRepository tacheRepository;

    public PhotoService(
            PhotoRepository photoRepository,
            ChantierRepository chantierRepository,
            RapportJournalierRepository rapportRepository,
            TacheRepository tacheRepository
    ) {
        this.photoRepository = photoRepository;
        this.chantierRepository = chantierRepository;
        this.rapportRepository = rapportRepository;
        this.tacheRepository = tacheRepository;
    }

    public List<PhotoDto> listerParChantier(Long chantierId) {
        return photoRepository.findByChantier_IdOrderByHorodatageDesc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public PhotoDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    Photo trouverEntite(Long id) {
        return photoRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Photo", id));
    }

    @Transactional
    public PhotoDto creer(PhotoRequest request) {
        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        RapportJournalier rapport = rapportRepository.findById(Long.valueOf(request.rapportId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Rapport journalier", request.rapportId()));

        Photo p = new Photo();
        p.setChantier(chantier);
        p.setRapport(rapport);
        appliquerRequest(p, request);

        return DtoMapper.toDto(photoRepository.save(p));
    }

    @Transactional
    public PhotoDto mettreAJour(Long id, PhotoRequest request) {
        Photo p = trouverEntite(id);
        appliquerRequest(p, request);
        return DtoMapper.toDto(photoRepository.save(p));
    }

    @Transactional
    public void supprimer(Long id) {
        if (!photoRepository.existsById(id)) {
            throw ResourceNotFoundException.of("Photo", id);
        }
        photoRepository.deleteById(id);
    }

    private void appliquerRequest(Photo p, PhotoRequest request) {
        p.setUrl(request.url());
        p.setLatitude(request.latitude());
        p.setLongitude(request.longitude());
        if (request.annotations() != null) {
            p.setAnnotations(request.annotations());
        }
        if (request.tacheId() != null) {
            Tache tache = tacheRepository.findById(Long.valueOf(request.tacheId()))
                    .orElseThrow(() -> ResourceNotFoundException.of("Tâche", request.tacheId()));
            p.setTache(tache);
        } else {
            p.setTache(null);
        }
    }
}
