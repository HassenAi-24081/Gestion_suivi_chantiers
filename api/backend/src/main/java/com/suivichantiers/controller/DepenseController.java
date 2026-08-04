package com.suivichantiers.controller;

import com.suivichantiers.dto.DepenseDto;
import com.suivichantiers.dto.DepenseRequest;
import com.suivichantiers.service.DepenseService;
import jakarta.validation.Valid;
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

    @GetMapping("/chantiers/{chantierId}/depenses")
    public List<DepenseDto> listerParChantier(@PathVariable Long chantierId) {
        return depenseService.listerParChantier(chantierId);
    }

    /** §12.3 — Répartition des dépenses validées par catégorie, pour le graphique budget. */
    @GetMapping("/chantiers/{chantierId}/depenses/repartition")
    public Map<String, Double> repartition(@PathVariable Long chantierId) {
        return depenseService.repartitionParCategorie(chantierId);
    }

    @GetMapping("/depenses/{id}")
    public DepenseDto obtenir(@PathVariable Long id) {
        return depenseService.obtenirParId(id);
    }

    @PostMapping("/depenses")
    public ResponseEntity<DepenseDto> creer(@Valid @RequestBody DepenseRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(depenseService.creer(request));
    }

    @PutMapping("/depenses/{id}")
    public DepenseDto mettreAJour(@PathVariable Long id, @Valid @RequestBody DepenseRequest request) {
        return depenseService.mettreAJour(id, request);
    }

    @DeleteMapping("/depenses/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id) {
        depenseService.supprimer(id);
        return ResponseEntity.noContent().build();
    }
}
