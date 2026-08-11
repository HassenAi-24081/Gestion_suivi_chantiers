package com.suivichantiers.controller;

import com.suivichantiers.dto.ChantierDto;
import com.suivichantiers.dto.ChantierIndicateursDto;
import com.suivichantiers.dto.ChantierRequest;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.ChantierService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Isolation multi-entreprise (voir security.EntrepriseGuard) : toutes les
 * opérations ci-dessous sont bornées à l'entreprise de l'utilisateur
 * authentifié (sauf Super Admin), en plus des permissions par rôle déjà
 * vérifiées par @PreAuthorize. Cette double vérification est appliquée
 * côté service — impossible à contourner par un appel direct à l'API.
 */
@RestController
@RequestMapping("/api/chantiers")
public class ChantierController {

    private final ChantierService chantierService;

    public ChantierController(ChantierService chantierService) {
        this.chantierService = chantierService;
    }

    @PreAuthorize("hasAuthority('CHANTIERS_CONSULTER')")
    @GetMapping
    public List<ChantierDto> lister(@AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return chantierService.listerTous(utilisateur);
    }

    @PreAuthorize("hasAuthority('CHANTIERS_CONSULTER')")
    @GetMapping("/{id}")
    public ChantierDto obtenir(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return chantierService.obtenirParId(id, utilisateur);
    }

    /**
     * Agrégats calculés (§12.1-12.3) : avancement réel/théorique, budget
     * consommé, indicateur de santé et courbes en S — alimente dashboard,
     * s_curve_chart et le badge de statut sans dupliquer la logique métier
     * côté mobile.
     */
    @PreAuthorize("hasAuthority('CHANTIERS_CONSULTER')")
    @GetMapping("/{id}/indicateurs")
    public ChantierIndicateursDto indicateurs(@PathVariable Long id,
                                               @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return chantierService.calculerIndicateurs(id, utilisateur);
    }

    @PreAuthorize("hasAuthority('CHANTIERS_GERER')")
    @PostMapping
    public ResponseEntity<ChantierDto> creer(@Valid @RequestBody ChantierRequest request,
                                              @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return ResponseEntity.status(HttpStatus.CREATED).body(chantierService.creer(request, utilisateur));
    }

    @PreAuthorize("hasAuthority('CHANTIERS_GERER')")
    @PutMapping("/{id}")
    public ChantierDto mettreAJour(@PathVariable Long id, @Valid @RequestBody ChantierRequest request,
                                    @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return chantierService.mettreAJour(id, request, utilisateur);
    }

    @PreAuthorize("hasAuthority('CHANTIERS_GERER')")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id,
                                           @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        chantierService.supprimer(id, utilisateur);
        return ResponseEntity.noContent().build();
    }
}
