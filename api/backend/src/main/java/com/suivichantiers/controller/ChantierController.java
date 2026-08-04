package com.suivichantiers.controller;

import com.suivichantiers.dto.ChantierDto;
import com.suivichantiers.dto.ChantierIndicateursDto;
import com.suivichantiers.dto.ChantierRequest;
import com.suivichantiers.service.ChantierService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/chantiers")
public class ChantierController {

    private final ChantierService chantierService;

    public ChantierController(ChantierService chantierService) {
        this.chantierService = chantierService;
    }

    @GetMapping
    public List<ChantierDto> lister() {
        return chantierService.listerTous();
    }

    @GetMapping("/{id}")
    public ChantierDto obtenir(@PathVariable Long id) {
        return chantierService.obtenirParId(id);
    }

    /**
     * Agrégats calculés (§12.1-12.3) : avancement réel/théorique, budget
     * consommé, indicateur de santé et courbes en S — alimente dashboard,
     * s_curve_chart et le badge de statut sans dupliquer la logique métier
     * côté mobile.
     */
    @GetMapping("/{id}/indicateurs")
    public ChantierIndicateursDto indicateurs(@PathVariable Long id) {
        return chantierService.calculerIndicateurs(id);
    }

    @PostMapping
    public ResponseEntity<ChantierDto> creer(@Valid @RequestBody ChantierRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(chantierService.creer(request));
    }

    @PutMapping("/{id}")
    public ChantierDto mettreAJour(@PathVariable Long id, @Valid @RequestBody ChantierRequest request) {
        return chantierService.mettreAJour(id, request);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id) {
        chantierService.supprimer(id);
        return ResponseEntity.noContent().build();
    }
}
