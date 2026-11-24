package com.suivichantiers.controller;

import com.suivichantiers.dto.AlerteDto;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.AlerteService;

import org.springframework.lang.NonNull;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api")
public class AlerteController {

    private final AlerteService alerteService;

    public AlerteController(AlerteService alerteService) {
        this.alerteService = alerteService;
    }

    @PreAuthorize("hasAuthority('ALERTES_CONSULTER')")
    @GetMapping("/utilisateurs/{utilisateurId}/alertes")
    public List<AlerteDto> listerParUtilisateur(
            @PathVariable Long utilisateurId,
            @RequestParam(name = "nonLues", defaultValue = "false") boolean nonLues,
            @AuthenticationPrincipal AuthenticatedUser utilisateur
    ) {
        return nonLues
                ? alerteService.listerNonLuesParUtilisateur(utilisateurId, utilisateur)
                : alerteService.listerParUtilisateur(utilisateurId, utilisateur);
    }

    @PreAuthorize("hasAuthority('ALERTES_CONSULTER')")
    @GetMapping("/chantiers/{chantierId}/alertes")
    public List<AlerteDto> listerParChantier(@PathVariable Long chantierId,
                                              @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return alerteService.listerParChantier(chantierId, utilisateur);
    }

    /** Recalcule les règles §12.2/12.3 pour le chantier et crée les alertes manquantes. */
    @PreAuthorize("hasAnyAuthority('CHANTIERS_GERER','TACHES_GERER')")
    @PostMapping("/chantiers/{chantierId}/alertes/generer")
    public List<AlerteDto> genererPourChantier(@PathVariable @NonNull Long chantierId,
                                                @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return alerteService.genererPourChantier(chantierId, utilisateur);
    }

    @PreAuthorize("hasAuthority('ALERTES_CONSULTER')")
    @PatchMapping("/alertes/{id}/lue")
    public AlerteDto marquerLue(@PathVariable @NonNull Long id,
                                 @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return alerteService.marquerLue(id, utilisateur);
    }
}
