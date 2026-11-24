package com.suivichantiers.service;

import com.suivichantiers.dto.TacheDto;
import com.suivichantiers.dto.TacheRequest;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Tache;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.TachePriorite;
import com.suivichantiers.model.enums.TacheStatut;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.TacheRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;
import com.suivichantiers.util.EnumMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.format.DateTimeFormatter;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Isolation multi-entreprise : une tâche n'a pas de lien direct vers
 * Entreprise ; son périmètre est toujours dérivé de son Chantier de
 * rattachement (voir security.EntrepriseGuard#verifierChantier).
 */
@Service
@Transactional(readOnly = true)
public class TacheService {

    private final TacheRepository tacheRepository;
    private final ChantierRepository chantierRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final EntrepriseGuard entrepriseGuard;
    private final EmailService emailService;

    private static final DateTimeFormatter FORMAT_DATE_EMAIL = DateTimeFormatter.ofPattern("dd/MM/yyyy");

    public TacheService(
            TacheRepository tacheRepository,
            ChantierRepository chantierRepository,
            UtilisateurRepository utilisateurRepository,
            EntrepriseGuard entrepriseGuard,
            EmailService emailService
    ) {
        this.tacheRepository = tacheRepository;
        this.chantierRepository = chantierRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.entrepriseGuard = entrepriseGuard;
        this.emailService = emailService;
    }

    public List<TacheDto> listerParChantier(Long chantierId, AuthenticatedUser utilisateur) {
        entrepriseGuard.verifierChantier(trouverChantier(chantierId), utilisateur);
        return tacheRepository.findByChantier_IdOrderByDateDebutAsc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public TacheDto obtenirParId(Long id, AuthenticatedUser utilisateur) {
        Tache t = trouverEntiteVerifiee(id, utilisateur);
        return DtoMapper.toDto(t);
    }

    Tache trouverEntite(Long id) {
        return tacheRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Tâche", id));
    }

    Tache trouverEntiteVerifiee(Long id, AuthenticatedUser utilisateur) {
        Tache t = trouverEntite(id);
        entrepriseGuard.verifierChantier(t.getChantier(), utilisateur);
        return t;
    }

    private Chantier trouverChantier(Long chantierId) {
        return chantierRepository.findById(chantierId)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", chantierId));
    }

    @Transactional
    public TacheDto creer(TacheRequest request, AuthenticatedUser utilisateur) {
        Tache t = new Tache();
        Chantier chantier = chantierRepository.findById(Long.valueOf(request.chantierId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", request.chantierId()));
        entrepriseGuard.verifierChantier(chantier, utilisateur);
        t.setChantier(chantier);
        appliquerRequest(t, request, chantier, utilisateur);
        Tache enregistree = tacheRepository.save(t);
        // Tâche neuve : tout responsable renseigné dès la création est par
        // définition une nouvelle affectation.
        notifierResponsableSiNouvelleAffectation(enregistree, null);
        return DtoMapper.toDto(enregistree);
    }

    @Transactional
    public TacheDto mettreAJour(Long id, TacheRequest request, AuthenticatedUser utilisateur) {
        Tache t = trouverEntiteVerifiee(id, utilisateur);
        Long ancienResponsableId = t.getResponsable() != null ? t.getResponsable().getId() : null;
        appliquerRequest(t, request, t.getChantier(), utilisateur);
        Tache enregistree = tacheRepository.save(t);
        notifierResponsableSiNouvelleAffectation(enregistree, ancienResponsableId);
        return DtoMapper.toDto(enregistree);
    }

    @Transactional
    public void supprimer(Long id, AuthenticatedUser utilisateur) {
        Tache t = trouverEntiteVerifiee(id, utilisateur);
        tacheRepository.delete(t);
    }

    private void appliquerRequest(Tache t, TacheRequest request, Chantier chantier, AuthenticatedUser utilisateur) {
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

        if (request.responsableId() != null && !request.responsableId().isBlank()) {
            Utilisateur responsable = utilisateurRepository.findById(Long.valueOf(request.responsableId()))
                    .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", request.responsableId()));
            // Le responsable d'une tâche doit appartenir à l'entreprise du chantier.
            verifierMemeEntreprise(responsable, chantier, request.responsableId());
            // Un Admin Entreprise (ni, a fortiori, un Super Admin) n'est pas
            // un rôle de terrain : il gère l'entreprise, il n'exécute pas de
            // tâches de chantier lui-même, et ne peut donc pas être désigné
            // responsable d'une tâche.
            if (responsable.getRole() != null
                    && (responsable.getRole().getNom() == RoleType.ADMIN_ENTREPRISE
                        || responsable.getRole().getNom() == RoleType.SUPER_ADMIN)) {
                throw new BadRequestException(
                        "Un Admin Entreprise ne peut pas être désigné responsable d'une tâche.");
            }
            t.setResponsable(responsable);
            // Affecter automatiquement le responsable à l'équipe du chantier :
            // un utilisateur à qui l'on confie une tâche doit apparaître dans
            // l'onglet Équipe sans étape manuelle supplémentaire. Idempotent
            // (Set) et sans effet sur le conducteur, qui reste un champ à
            // part (voir Chantier#conducteur).
            ajouterAEquipeSiAbsent(chantier, responsable);
        } else {
            t.setResponsable(null);
        }

        if (request.dependances() != null) {
            Set<Tache> deps = new HashSet<>();
            for (String depId : request.dependances()) {
                Tache dep = tacheRepository.findById(Long.valueOf(depId))
                        .orElseThrow(() -> ResourceNotFoundException.of("Tâche (dépendance)", depId));
                // Une dépendance doit pointer vers une tâche de la même entreprise.
                entrepriseGuard.verifierChantier(dep.getChantier(), utilisateur);
                deps.add(dep);
            }
            t.setDependances(deps);
        }
    }

    /**
     * Ajoute {@code utilisateur} à {@link Chantier#getEquipe()} s'il n'y
     * est pas déjà, et persiste le chantier le cas échéant. Appelé quand
     * une tâche se voit assigner un responsable — voir appliquerRequest.
     * Ne fait rien pour un utilisateur déjà membre (évite un UPDATE
     * inutile sur la table de jointure chantier_affectation).
     */
    private void ajouterAEquipeSiAbsent(Chantier chantier, Utilisateur utilisateur) {
        if (chantier.getEquipe().add(utilisateur)) {
            chantierRepository.save(chantier);
        }
    }

    private void verifierMemeEntreprise(Utilisateur u, Chantier chantier, String refId) {
        Long entrepriseChantier = chantier.getEntreprise() != null ? chantier.getEntreprise().getId() : null;
        Long entrepriseUtilisateur = u.getEntreprise() != null ? u.getEntreprise().getId() : null;
        if (entrepriseChantier == null || !entrepriseChantier.equals(entrepriseUtilisateur)) {
            throw new BadRequestException(
                    "L'utilisateur " + refId + " n'appartient pas à l'entreprise de ce chantier.");
        }
    }

    /**
     * Envoie un e-mail au responsable d'une tâche uniquement quand
     * l'affectation vient réellement de changer (nouvelle tâche avec
     * responsable, ou responsable différent de celui d'avant la mise à
     * jour) — jamais à chaque simple modification d'une tâche dont le
     * responsable reste le même, pour éviter de spammer l'utilisateur à
     * chaque changement d'avancement ou de description.
     *
     * Un incident d'envoi ne doit jamais faire échouer l'opération métier
     * (création/modification de la tâche) : voir EmailService, dont toutes
     * les implémentations interceptent déjà leurs propres erreurs.
     */
    private void notifierResponsableSiNouvelleAffectation(Tache t, Long ancienResponsableId) {
        Utilisateur responsable = t.getResponsable();
        if (responsable == null) {
            return;
        }
        if (ancienResponsableId != null && ancienResponsableId.equals(responsable.getId())) {
            return;
        }
        if (responsable.getEmail() == null || responsable.getEmail().isBlank()) {
            return;
        }
        String prenom = responsable.getPrenom() != null && !responsable.getPrenom().isBlank()
                ? responsable.getPrenom()
                : responsable.getNom();

        emailService.envoyerNotificationAffectationTache(
                responsable.getEmail(),
                prenom,
                t.getTitre(),
                t.getDescription(),
                t.getChantier().getNom(),
                t.getDateDebut() != null ? t.getDateDebut().format(FORMAT_DATE_EMAIL) : "—",
                t.getDateFin() != null ? t.getDateFin().format(FORMAT_DATE_EMAIL) : "—",
                labelPriorite(t.getPriorite()),
                labelStatut(t.getStatut())
        );
    }

    private String labelStatut(TacheStatut statut) {
        if (statut == null) return "—";
        return switch (statut) {
            case A_FAIRE -> "À faire";
            case EN_COURS -> "En cours";
            case TERMINEE -> "Terminée";
        };
    }

    private String labelPriorite(TachePriorite priorite) {
        if (priorite == null) return "—";
        return switch (priorite) {
            case BASSE -> "Basse";
            case NORMALE -> "Normale";
            case HAUTE -> "Haute";
            case CRITIQUE -> "Critique";
        };
    }
}
