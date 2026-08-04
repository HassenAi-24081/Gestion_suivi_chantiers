package com.suivichantiers.controller;

import com.suivichantiers.dto.TacheDto;
import com.suivichantiers.dto.TacheRequest;
import com.suivichantiers.service.TacheService;
import jakarta.validation.Valid;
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

    @GetMapping("/chantiers/{chantierId}/taches")
    public List<TacheDto> listerParChantier(@PathVariable Long chantierId) {
        return tacheService.listerParChantier(chantierId);
    }

    @GetMapping("/taches/{id}")
    public TacheDto obtenir(@PathVariable Long id) {
        return tacheService.obtenirParId(id);
    }

    @PostMapping("/taches")
    public ResponseEntity<TacheDto> creer(@Valid @RequestBody TacheRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(tacheService.creer(request));
    }

    @PutMapping("/taches/{id}")
    public TacheDto mettreAJour(@PathVariable Long id, @Valid @RequestBody TacheRequest request) {
        return tacheService.mettreAJour(id, request);
    }

    @DeleteMapping("/taches/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id) {
        tacheService.supprimer(id);
        return ResponseEntity.noContent().build();
    }
}
