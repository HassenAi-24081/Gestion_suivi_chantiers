package com.suivichantiers.controller;

import com.suivichantiers.dto.EntrepriseDto;
import com.suivichantiers.dto.EntrepriseRequest;
import com.suivichantiers.service.EntrepriseService;
import jakarta.validation.Valid;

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

    @GetMapping
    public List<EntrepriseDto> lister() {
        return entrepriseService.lister();
    }

    @PostMapping
    public ResponseEntity<EntrepriseDto> creer(@Valid @RequestBody EntrepriseRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(entrepriseService.creer(request));
    }

    @GetMapping("/{id}")
    public EntrepriseDto obtenir(@PathVariable Long id) {
        return entrepriseService.obtenirParId(id);
    }
}
