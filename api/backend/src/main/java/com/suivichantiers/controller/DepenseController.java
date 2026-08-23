package com.suivichantiers.controller;

import com.suivichantiers.dto.DepenseDto;
import com.suivichantiers.dto.DepenseRequest;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.DepenseService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class DepenseController {

    private final DepenseService depenseService;

    public DepenseController(DepenseService depenseService) {
        this.depenseService = depenseService;
    }

    /** Réservé à Admin Entreprise / Conducteur — voir Permission#BUDGET_CONSULTER. */
    @PreAuthorize("hasAuthority('BUDGET_CONSULTER')")
    @GetMapping("/chantiers/{chantierId}/depenses")
    public List<DepenseDto> listerParChantier(@PathVariable Long chantierId,
                                               @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return depenseService.listerParChantier(chantierId, utilisateur);
    }

    /**
     * §12.3 — Répartition des dépenses validées par catégorie, pour le
     * graphique budget. Réservé à Admin Entreprise / Conducteur — voir
     * Permission#BUDGET_CONSULTER.
     */
    @PreAuthorize("hasAuthority('BUDGET_CONSULTER')")
    @GetMapping("/chantiers/{chantierId}/depenses/repartition")
    public Map<String, Double> repartition(@PathVariable Long chantierId,
                                            @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return depenseService.repartitionParCategorie(chantierId, utilisateur);
    }

    /** Réservé à Admin Entreprise / Conducteur — voir Permission#BUDGET_CONSULTER. */
    @PreAuthorize("hasAuthority('BUDGET_CONSULTER')")
    @GetMapping("/depenses/{id}")
    public DepenseDto obtenir(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return depenseService.obtenirParId(id, utilisateur);
    }

    @PreAuthorize("hasAuthority('DEPENSES_CREER')")
    @PostMapping("/depenses")
    public ResponseEntity<DepenseDto> creer(@Valid @RequestBody DepenseRequest request,
                                             @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return ResponseEntity.status(HttpStatus.CREATED).body(depenseService.creer(request, utilisateur));
    }

    @PreAuthorize("hasAuthority('DEPENSES_VALIDER')")
    @PutMapping("/depenses/{id}")
    public DepenseDto mettreAJour(@PathVariable Long id, @Valid @RequestBody DepenseRequest request,
                                   @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return depenseService.mettreAJour(id, request, utilisateur);
    }

    @PreAuthorize("hasAnyAuthority('DEPENSES_VALIDER','DEPENSES_CREER')")
    @DeleteMapping("/depenses/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id,
                                           @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        depenseService.supprimer(id, utilisateur);
        return ResponseEntity.noContent().build();
    }
}
