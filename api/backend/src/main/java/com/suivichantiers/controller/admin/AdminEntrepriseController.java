package com.suivichantiers.controller.admin;

import com.suivichantiers.dto.EntrepriseDto;
import com.suivichantiers.dto.EntrepriseRejetRequest;
import com.suivichantiers.model.enums.StatutValidationEntreprise;
import com.suivichantiers.service.EntrepriseService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Gestion des entreprises par le Super Admin : file d'attente de
 * validation des documents justificatifs, validation, rejet.
 *
 * Voir la remarque de sécurité dans AdminAuthController : ces routes
 * doivent être protégées (Super Admin authentifié) avant mise en
 * production. En attendant, superAdminId est passé explicitement en
 * paramètre par l'appelant (interface web) ; il sera remplacé par
 * l'utilisateur authentifié une fois la couche de sécurité en place.
 */
@RestController
@RequestMapping("/api/admin/entreprises")
public class AdminEntrepriseController {

    private final EntrepriseService entrepriseService;

    public AdminEntrepriseController(EntrepriseService entrepriseService) {
        this.entrepriseService = entrepriseService;
    }

    @GetMapping
    public List<EntrepriseDto> lister(@RequestParam(required = false) StatutValidationEntreprise statut) {
        return statut == null ? entrepriseService.lister() : entrepriseService.listerParStatut(statut);
    }

    @GetMapping("/en-attente")
    public List<EntrepriseDto> listerEnAttente() {
        return entrepriseService.listerParStatut(StatutValidationEntreprise.EN_ATTENTE);
    }

    @PutMapping("/{id}/valider")
    public EntrepriseDto valider(@PathVariable Long id, @RequestParam Long superAdminId) {
        return entrepriseService.valider(id, superAdminId);
    }

    @PutMapping("/{id}/rejeter")
    public EntrepriseDto rejeter(@PathVariable Long id, @RequestParam Long superAdminId,
                                  @Valid @RequestBody EntrepriseRejetRequest request) {
        return entrepriseService.rejeter(id, superAdminId, request.motif());
    }
}
