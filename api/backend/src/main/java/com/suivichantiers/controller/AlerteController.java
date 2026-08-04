package com.suivichantiers.controller;

import com.suivichantiers.dto.AlerteDto;
import com.suivichantiers.service.AlerteService;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api")
public class AlerteController {

    private final AlerteService alerteService;

    public AlerteController(AlerteService alerteService) {
        this.alerteService = alerteService;
    }

    @GetMapping("/utilisateurs/{utilisateurId}/alertes")
    public List<AlerteDto> listerParUtilisateur(
            @PathVariable Long utilisateurId,
            @RequestParam(name = "nonLues", defaultValue = "false") boolean nonLues
    ) {
        return nonLues
                ? alerteService.listerNonLuesParUtilisateur(utilisateurId)
                : alerteService.listerParUtilisateur(utilisateurId);
    }

    @GetMapping("/chantiers/{chantierId}/alertes")
    public List<AlerteDto> listerParChantier(@PathVariable Long chantierId) {
        return alerteService.listerParChantier(chantierId);
    }

    /** Recalcule les règles §12.2/12.3 pour le chantier et crée les alertes manquantes. */
    @PostMapping("/chantiers/{chantierId}/alertes/generer")
    public List<AlerteDto> genererPourChantier(@PathVariable Long chantierId) {
        return alerteService.genererPourChantier(chantierId);
    }

    @PatchMapping("/alertes/{id}/lue")
    public AlerteDto marquerLue(@PathVariable Long id) {
        return alerteService.marquerLue(id);
    }
}
