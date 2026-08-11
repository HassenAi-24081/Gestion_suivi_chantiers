package com.suivichantiers.controller;

import com.suivichantiers.dto.EntrepriseDto;
import com.suivichantiers.dto.EntrepriseRequest;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.EntrepriseService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * Inscription publique d'une entreprise (app mobile ou web), avec dépôt du
 * document justificatif. L'entreprise créée démarre au statut EN_ATTENTE ;
 * sa validation est réservée au Super Admin — voir AdminEntrepriseController.
 */
@RestController
@RequestMapping("/api/entreprises")
public class EntrepriseController {

    private final EntrepriseService entrepriseService;

    public EntrepriseController(EntrepriseService entrepriseService) {
        this.entrepriseService = entrepriseService;
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISES_GERER','ENTREPRISES_VALIDER')")
    @GetMapping
    public List<EntrepriseDto> lister() {
        return entrepriseService.lister();
    }

    @PostMapping
    public ResponseEntity<EntrepriseDto> creer(@Valid @RequestBody EntrepriseRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(entrepriseService.creer(request));
    }

    /**
     * Aucune restriction par permission ici (au-delà de l'authentification
     * globale, cf. SecurityConfig) : tout utilisateur authentifié doit
     * pouvoir consulter les informations de base de SA PROPRE entreprise
     * ("User Profile"). Le contrôle d'accès fin (gestion plateforme vs.
     * propre entreprise uniquement) est appliqué dans
     * EntrepriseService#obtenirParId.
     */
    @GetMapping("/{id}")
    public EntrepriseDto obtenir(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return entrepriseService.obtenirParId(id, utilisateur);
    }
}

