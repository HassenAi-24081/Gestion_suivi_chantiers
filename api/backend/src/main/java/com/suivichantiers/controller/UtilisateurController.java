package com.suivichantiers.controller;

import com.suivichantiers.dto.UtilisateurDto;
import com.suivichantiers.dto.UtilisateurRequest;
import com.suivichantiers.service.UtilisateurService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/utilisateurs")
public class UtilisateurController {

    private final UtilisateurService utilisateurService;

    public UtilisateurController(UtilisateurService utilisateurService) {
        this.utilisateurService = utilisateurService;
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @GetMapping
    public List<UtilisateurDto> lister() {
        return utilisateurService.listerTous();
    }

    @GetMapping("/{id}")
    public UtilisateurDto obtenir(@PathVariable Long id) {
        return utilisateurService.obtenirParId(id);
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @PutMapping("/{id}")
    public UtilisateurDto mettreAJour(@PathVariable Long id, @Valid @RequestBody UtilisateurRequest request) {
        return utilisateurService.mettreAJour(id, request);
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id) {
        utilisateurService.supprimer(id);
        return ResponseEntity.noContent().build();
    }
}
