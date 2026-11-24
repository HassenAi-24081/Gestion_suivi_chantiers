package com.suivichantiers.controller.admin;

import com.suivichantiers.dto.DemandeEntrepriseDto;
import com.suivichantiers.dto.EntrepriseDto;
import com.suivichantiers.dto.EntrepriseRejetRequest;
import com.suivichantiers.model.enums.StatutValidationEntreprise;
import com.suivichantiers.service.DemandeEntrepriseService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Gestion des demandes de création d'entreprise par le Super Admin : file
 * d'attente, approbation (création de l'Entreprise + du compte
 * ADMIN_ENTREPRISE, voir DemandeEntrepriseService#approuver), rejet.
 *
 * Protégé par @PreAuthorize("hasAuthority('ENTREPRISES_VALIDER')") — même
 * permission que AdminEntrepriseController, pour rester cohérent avec le
 * mécanisme de validation existant.
 */
@RestController
@RequestMapping("/api/admin/demandes-entreprise")
@PreAuthorize("hasAuthority('ENTREPRISES_VALIDER')")
public class AdminDemandeEntrepriseController {

    private final DemandeEntrepriseService demandeEntrepriseService;

    public AdminDemandeEntrepriseController(DemandeEntrepriseService demandeEntrepriseService) {
        this.demandeEntrepriseService = demandeEntrepriseService;
    }

    @GetMapping
    public List<DemandeEntrepriseDto> lister(@RequestParam(required = false) StatutValidationEntreprise statut) {
        return statut == null ? demandeEntrepriseService.lister() : demandeEntrepriseService.listerParStatut(statut);
    }

    @GetMapping("/en-attente")
    public List<DemandeEntrepriseDto> listerEnAttente() {
        return demandeEntrepriseService.listerParStatut(StatutValidationEntreprise.EN_ATTENTE);
    }

    @GetMapping("/{id}")
    public DemandeEntrepriseDto obtenir(@PathVariable Long id) {
        return demandeEntrepriseService.obtenirParId(id);
    }

    /**
     * Approuve la demande : crée l'Entreprise et le compte ADMIN_ENTREPRISE,
     * envoie les identifiants temporaires, puis supprime la demande. La
     * demande n'existe donc plus à l'issue de l'appel — la réponse renvoie
     * l'Entreprise nouvellement créée.
     */
    @PutMapping("/{id}/approuver")
    public ResponseEntity<EntrepriseDto> approuver(@PathVariable Long id, @RequestParam Long superAdminId) {
        return ResponseEntity.ok(demandeEntrepriseService.approuver(id, superAdminId));
    }

    @PutMapping("/{id}/rejeter")
    public DemandeEntrepriseDto rejeter(@PathVariable Long id, @RequestParam Long superAdminId,
                                         @Valid @RequestBody EntrepriseRejetRequest request) {
        return demandeEntrepriseService.rejeter(id, superAdminId, request.motif());
    }
}
