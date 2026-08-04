package com.suivichantiers.controller;

import com.suivichantiers.dto.RapportJournalierDto;
import com.suivichantiers.dto.RapportJournalierRequest;
import com.suivichantiers.model.enums.StatutValidationRapport;
import com.suivichantiers.service.RapportJournalierService;
import com.suivichantiers.util.EnumMapper;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class RapportJournalierController {

    private final RapportJournalierService rapportService;

    public RapportJournalierController(RapportJournalierService rapportService) {
        this.rapportService = rapportService;
    }

    @GetMapping("/chantiers/{chantierId}/rapports")
    public List<RapportJournalierDto> listerParChantier(@PathVariable Long chantierId) {
        return rapportService.listerParChantier(chantierId);
    }

    @GetMapping("/rapports/{id}")
    public RapportJournalierDto obtenir(@PathVariable Long id) {
        return rapportService.obtenirParId(id);
    }

    @PostMapping("/rapports")
    public ResponseEntity<RapportJournalierDto> creer(@Valid @RequestBody RapportJournalierRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(rapportService.creer(request));
    }

    @PutMapping("/rapports/{id}")
    public RapportJournalierDto mettreAJour(@PathVariable Long id, @Valid @RequestBody RapportJournalierRequest request) {
        return rapportService.mettreAJour(id, request);
    }

    /** Body attendu : {"statut": "valide" | "rejete" | "enAttenteValidation" | "brouillon"} */
    @PatchMapping("/rapports/{id}/validation")
    public RapportJournalierDto valider(@PathVariable Long id, @RequestBody Map<String, String> body) {
        StatutValidationRapport statut = EnumMapper.statutValidationFromDart(body.get("statut"));
        return rapportService.valider(id, statut);
    }

    @DeleteMapping("/rapports/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id) {
        rapportService.supprimer(id);
        return ResponseEntity.noContent().build();
    }
}
