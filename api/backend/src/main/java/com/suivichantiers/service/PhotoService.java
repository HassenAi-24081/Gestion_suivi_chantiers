package com.suivichantiers.service;

import com.suivichantiers.dto.PhotoDto;
import com.suivichantiers.dto.PhotoRequest;
import com.suivichantiers.exception.BadRequestException;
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
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Objects;

/**
 * Isolation multi-entreprise : une photo n'a pas de lien direct vers
 * Entreprise ; son périmètre est toujours dérivé de son Chantier de
 * rattachement (voir security.EntrepriseGuard#verifierChantier).
 */
@Service
@Transactional(readOnly = true)
public class PhotoService {

    private final PhotoRepository photoRepository;
    private final ChantierRepository chantierRepository;
    private final RapportJournalierRepository rapportRepository;
    private final TacheRepository tacheRepository;
    private final EntrepriseGuard entrepriseGuard;

    public PhotoService(
            PhotoRepository photoRepository,
            ChantierRepository chantierRepository,
            RapportJournalierRepository rapportRepository,
            TacheRepository tacheRepository,
            EntrepriseGuard entrepriseGuard
    ) {
        this.photoRepository = photoRepository;
        this.chantierRepository = chantierRepository;
        this.rapportRepository = rapportRepository;
        this.tacheRepository = tacheRepository;
        this.entrepriseGuard = entrepriseGuard;
    }

    public List<PhotoDto> listerParChantier(Long chantierId, AuthenticatedUser utilisateur) {
        entrepriseGuard.verifierChantier(trouverChantier(chantierId), utilisateur);
        return photoRepository.findByChantier_IdOrderByHorodatageDesc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public PhotoDto obtenirParId(Long id, AuthenticatedUser utilisateur) {
        return DtoMapper.toDto(trouverEntiteVerifiee(id, utilisateur));
    }

    Photo trouverEntite(Long id) {
        return photoRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Photo", id));
    }

    Photo trouverEntiteVerifiee(Long id, AuthenticatedUser utilisateur) {
        Photo p = trouverEntite(id);
        entrepriseGuard.verifierChantier(p.getChantier(), utilisateur);
        return p;
    }

    private Chantier trouverChantier(Long chantierId) {
        return chantierRepository.findById(chantierId)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", chantierId));
    }

    @Transactional
    public PhotoDto creer(PhotoRequest request, AuthenticatedUser utilisateur) {
        if (request.idClientSync() != null) {
            var existante = photoRepository.findByIdClientSync(request.idClientSync());
            if (existante.isPresent()) {
                // Même principe que RapportJournalierService#creer : un ré-envoi de
                // la file de synchronisation hors ligne ne doit pas créer de
                // doublon, mais l'appartenance à l'entreprise est quand même
                // vérifiée avant de renvoyer la photo dédupliquée.
                entrepriseGuard.verifierChantier(existante.get().getChantier(), utilisateur);
                return DtoMapper.toDto(existante.get());
            }
        }

        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        entrepriseGuard.verifierChantier(chantier, utilisateur);

        RapportJournalier rapport = rapportRepository.findById(Long.valueOf(request.rapportId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Rapport journalier", request.rapportId()));
        if (!Objects.equals(rapport.getChantier().getId(), chantier.getId())) {
            throw new BadRequestException("Ce rapport journalier n'appartient pas au chantier indiqué.");
        }

        Photo p = new Photo();
        p.setChantier(chantier);
        p.setRapport(rapport);
        p.setIdClientSync(request.idClientSync());
        appliquerRequest(p, request, chantier);

        return DtoMapper.toDto(photoRepository.save(p));
    }

    @Transactional
    public PhotoDto mettreAJour(Long id, PhotoRequest request, AuthenticatedUser utilisateur) {
        Photo p = trouverEntiteVerifiee(id, utilisateur);
        appliquerRequest(p, request, p.getChantier());
        return DtoMapper.toDto(photoRepository.save(p));
    }

    @Transactional
    public void supprimer(Long id, AuthenticatedUser utilisateur) {
        Photo p = trouverEntiteVerifiee(id, utilisateur);
        photoRepository.delete(p);
    }

    private void appliquerRequest(Photo p, PhotoRequest request, Chantier chantier) {
        p.setUrl(request.url());
        p.setLatitude(request.latitude());
        p.setLongitude(request.longitude());
        if (request.annotations() != null) {
            p.setAnnotations(request.annotations());
        }
        if (request.tacheId() != null) {
            Tache tache = tacheRepository.findById(Long.valueOf(request.tacheId()))
                    .orElseThrow(() -> ResourceNotFoundException.of("Tâche", request.tacheId()));
            if (!Objects.equals(tache.getChantier().getId(), chantier.getId())) {
                throw new BadRequestException("Cette tâche n'appartient pas au chantier de la photo.");
            }
            p.setTache(tache);
        } else {
            p.setTache(null);
        }
    }
}
