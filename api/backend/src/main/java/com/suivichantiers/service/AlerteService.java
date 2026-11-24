package com.suivichantiers.service;

import com.suivichantiers.dto.AlerteDto;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Alerte;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.ChantierStatut;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.model.enums.TypeAlerte;
import com.suivichantiers.repository.AlerteRepository;
import com.suivichantiers.repository.ChantierRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;

import jakarta.validation.constraints.NotNull;

import org.springframework.lang.NonNull;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;

/**
 * §12.2/12.3 : génère automatiquement une alerte quand un chantier bascule
 * en vigilance/critique (retard ou dépassement budgétaire), notifiée
 * (§12.4) au conducteur de travaux et/ou à la direction selon le type.
 *
 * Isolation multi-entreprise : une alerte est toujours consultée soit par
 * son destinataire (self), soit par l'encadrement de la même entreprise que
 * le chantier concerné — jamais par un tiers d'une autre entreprise, même
 * s'il connaît/devine l'id.
 */
@Service
@Transactional(readOnly = true)
public class AlerteService {

    private static final Set<RoleType> ROLES_ENCADREMENT =
            Set.of(RoleType.ADMIN_ENTREPRISE, RoleType.SUPER_ADMIN);

    private final AlerteRepository alerteRepository;
    private final ChantierRepository chantierRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final ChantierService chantierService;
    private final EntrepriseGuard entrepriseGuard;

    public AlerteService(
            AlerteRepository alerteRepository,
            ChantierRepository chantierRepository,
            UtilisateurRepository utilisateurRepository,
            ChantierService chantierService,
            EntrepriseGuard entrepriseGuard) {
        this.alerteRepository = alerteRepository;
        this.chantierRepository = chantierRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.chantierService = chantierService;
        this.entrepriseGuard = entrepriseGuard;
    }

    /**
     * Un utilisateur ne peut consulter que ses propres alertes, sauf un
     * rôle d'encadrement (admin entreprise / super admin) consultant celles
     * d'un membre de sa propre entreprise.
     */
    public List<AlerteDto> listerParUtilisateur(Long utilisateurId, AuthenticatedUser demandeur) {
        verifierAccesUtilisateurCible(utilisateurId, demandeur);
        return alerteRepository.findByUtilisateur_IdOrderByDateDeclenchementDesc(utilisateurId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public List<AlerteDto> listerNonLuesParUtilisateur(Long utilisateurId, AuthenticatedUser demandeur) {
        verifierAccesUtilisateurCible(utilisateurId, demandeur);
        return alerteRepository.findByUtilisateur_IdAndLueFalseOrderByDateDeclenchementDesc(utilisateurId)
                .stream().map(DtoMapper::toDto).toList();
    }

    public List<AlerteDto> listerParChantier(Long chantierId, AuthenticatedUser demandeur) {
        Chantier chantier = chantierRepository.findById(chantierId)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", chantierId));
        entrepriseGuard.verifierChantier(chantier, demandeur);
        return alerteRepository.findByChantier_IdOrderByDateDeclenchementDesc(chantierId)
                .stream().map(DtoMapper::toDto).toList();
    }

    @Transactional
    public AlerteDto marquerLue(@NonNull Long id, AuthenticatedUser demandeur) {
        Alerte a = alerteRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Alerte", id));
        entrepriseGuard.verifierChantier(a.getChantier(), demandeur);
        boolean estDestinataire = demandeur != null && demandeur.estAuteur(a.getUtilisateur().getId());
        boolean estEncadrement = demandeur != null && ROLES_ENCADREMENT.contains(demandeur.getRole());
        if (!estDestinataire && !estEncadrement) {
            throw new AccessDeniedException("Seul le destinataire de l'alerte (ou l'encadrement) peut la marquer lue.");
        }
        a.setLue(true);
        return DtoMapper.toDto(alerteRepository.save(a));
    }

    /**
     * Évalue les règles §12.2 (retard) et §12.3 (budget) pour un chantier et
     * crée les alertes correspondantes si le seuil est franchi et qu'aucune
     * alerte équivalente non lue n'existe déjà (évite le spam de doublons).
     */
    @Transactional
    public List<AlerteDto> genererPourChantier(@NonNull Long chantierId, AuthenticatedUser demandeur) {
        Chantier chantier = chantierRepository.findById(chantierId)
                .orElseThrow(() -> ResourceNotFoundException.of("Chantier", chantierId));
        entrepriseGuard.verifierChantier(chantier, demandeur);

        if (chantier.getStatut() != ChantierStatut.EN_COURS) {
            return List.of();
        }

        LocalDateTime maintenant = LocalDateTime.now();
        double avancementReel = chantierService.avancementReel(chantierId);
        double avancementTheorique = chantierService.avancementTheorique(chantierId, maintenant);
        double ecart = avancementTheorique - avancementReel;
        double tauxBudget = chantierService.tauxConsommationBudget(chantier);

        List<AlerteDto> creees = new java.util.ArrayList<>();

        if (ecart > chantier.getToleranceRetard()) {
            creerSiAbsente(chantier, TypeAlerte.RETARD, ecart,
                    "Avancement réel inférieur de %.1f points à l'avancement théorique.".formatted(ecart))
                    .ifPresent(creees::add);
        }

        if (tauxBudget > chantier.getSeuilAlerteBudget()) {
            creerSiAbsente(chantier, TypeAlerte.BUDGET, tauxBudget,
                    "Budget consommé à %.0f%% du budget prévu.".formatted(tauxBudget * 100))
                    .ifPresent(creees::add);
        }

        return creees;
    }

    private java.util.Optional<AlerteDto> creerSiAbsente(Chantier chantier, TypeAlerte type, double seuil,
            String message) {
        boolean dejaPresente = alerteRepository.findByChantier_IdOrderByDateDeclenchementDesc(chantier.getId())
                .stream()
                .anyMatch(a -> a.getType() == type && !a.isLue());
        if (dejaPresente) {
            return java.util.Optional.empty();
        }

        Utilisateur destinataire = destinataire(chantier, type);
        if (destinataire == null) {
            return java.util.Optional.empty();
        }

        Alerte a = new Alerte();
        a.setChantier(chantier);
        a.setUtilisateur(destinataire);
        a.setType(type);
        a.setSeuil(seuil);
        a.setMessage(message);
        a.setDateDeclenchement(LocalDateTime.now());
        a.setLue(false);

        return java.util.Optional.of(DtoMapper.toDto(alerteRepository.save(a)));
    }

    /**
     * §12.4 — destinataire selon le type : conducteur pour le retard, direction
     * pour le budget.
     */
    private Utilisateur destinataire(Chantier chantier, TypeAlerte type) {
        RoleType roleVise = type == TypeAlerte.RETARD ? RoleType.CONDUCTEUR : RoleType.ADMIN_ENTREPRISE;
        return chantier.getEquipe().stream()
                .filter(u -> u.getRole() != null && u.getRole().getNom() == roleVise)
                .findFirst()
                .orElse(null);
    }

    /**
     * Vérifie que le demandeur peut consulter les alertes de l'utilisateur
     * ciblé : soit c'est lui-même, soit c'est un rôle d'encadrement de la
     * même entreprise que la cible, soit un Super Admin.
     */
    private void verifierAccesUtilisateurCible(Long utilisateurCibleId, AuthenticatedUser demandeur) {
        if (entrepriseGuard.estSuperAdmin(demandeur)) {
            return;
        }
        if (entrepriseGuard.estSoiMeme(utilisateurCibleId, demandeur)) {
            return;
        }
        Utilisateur cible = utilisateurRepository.findById(utilisateurCibleId)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", utilisateurCibleId));
        boolean estEncadrement = demandeur != null && ROLES_ENCADREMENT.contains(demandeur.getRole());
        if (!estEncadrement) {
            throw new AccessDeniedException("Vous ne pouvez consulter que vos propres alertes.");
        }
        entrepriseGuard.verifierUtilisateurCible(cible, demandeur);
    }
}
