package com.suivichantiers.controller;

import com.suivichantiers.dto.TacheDto;
import com.suivichantiers.dto.TacheRequest;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.TacheService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api")
public class TacheController {

    private final TacheService tacheService;

    public TacheController(TacheService tacheService) {
        this.tacheService = tacheService;
    }

    @PreAuthorize("hasAuthority('TACHES_CONSULTER')")
    @GetMapping("/chantiers/{chantierId}/taches")
    public List<TacheDto> listerParChantier(@PathVariable Long chantierId,
                                             @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return tacheService.listerParChantier(chantierId, utilisateur);
    }

    @PreAuthorize("hasAuthority('TACHES_CONSULTER')")
    @GetMapping("/taches/{id}")
    public TacheDto obtenir(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return tacheService.obtenirParId(id, utilisateur);
    }

    @PreAuthorize("hasAuthority('TACHES_GERER')")
    @PostMapping("/taches")
    public ResponseEntity<TacheDto> creer(@Valid @RequestBody TacheRequest request,
                                           @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return ResponseEntity.status(HttpStatus.CREATED).body(tacheService.creer(request, utilisateur));
    }

    @PreAuthorize("hasAuthority('TACHES_GERER')")
    @PutMapping("/taches/{id}")
    public TacheDto mettreAJour(@PathVariable Long id, @Valid @RequestBody TacheRequest request,
                                 @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return tacheService.mettreAJour(id, request, utilisateur);
    }

    @PreAuthorize("hasAuthority('TACHES_GERER')")
    @DeleteMapping("/taches/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id,
                                           @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        tacheService.supprimer(id, utilisateur);
        return ResponseEntity.noContent().build();
    }
}
