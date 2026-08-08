package com.suivichantiers.controller;

import com.suivichantiers.dto.RapportJournalierDto;
import com.suivichantiers.dto.RapportJournalierRequest;
import com.suivichantiers.model.enums.StatutValidationRapport;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.RapportJournalierService;
import com.suivichantiers.util.EnumMapper;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Rapports journaliers — permissions alignées sur la matrice §6.2 :
 * RAPPORTS_CONSULTER (lecture, tous rôles de terrain/encadrement),
 * RAPPORTS_CREER (saisie/édition avant approbation — chef de chantier,
 * ingénieur) et RAPPORTS_VALIDER (approbation/rejet — conducteur, admin
 * entreprise, super admin). Le Client n'a aucune de ces permissions et
 * n'a donc pas accès aux rapports journaliers, conformément au tableau
 * de permissions du rapport de stage.
 */
@RestController
@RequestMapping("/api")
public class RapportJournalierController {

    private final RapportJournalierService rapportService;

    public RapportJournalierController(RapportJournalierService rapportService) {
        this.rapportService = rapportService;
    }

    @PreAuthorize("hasAuthority('RAPPORTS_CONSULTER')")
    @GetMapping("/chantiers/{chantierId}/rapports")
    public List<RapportJournalierDto> listerParChantier(@PathVariable Long chantierId) {
        return rapportService.listerParChantier(chantierId);
    }

    @PreAuthorize("hasAuthority('RAPPORTS_CONSULTER')")
    @GetMapping("/rapports/{id}")
    public RapportJournalierDto obtenir(@PathVariable Long id) {
        return rapportService.obtenirParId(id);
    }

    /** Saisie d'un nouveau rapport — réservée au chef de chantier (et rôles assimilés). */
    @PreAuthorize("hasAuthority('RAPPORTS_CREER')")
    @PostMapping("/rapports")
    public ResponseEntity<RapportJournalierDto> creer(
            @Valid @RequestBody RapportJournalierRequest request,
            @AuthenticationPrincipal AuthenticatedUser utilisateur
    ) {
        return ResponseEntity.status(HttpStatus.CREATED).body(rapportService.creer(request, utilisateur));
    }

    /**
     * Modification du contenu — réservée à l'auteur (ou à l'encadrement),
     * et refusée si le rapport a déjà été approuvé (voir
     * RapportJournalierService#verifierModifiable — appliqué côté service,
     * donc impossible à contourner même en appelant l'API directement).
     */
    @PreAuthorize("hasAuthority('RAPPORTS_CREER')")
    @PutMapping("/rapports/{id}")
    public RapportJournalierDto mettreAJour(
            @PathVariable Long id,
            @Valid @RequestBody RapportJournalierRequest request,
            @AuthenticationPrincipal AuthenticatedUser utilisateur
    ) {
        return rapportService.mettreAJour(id, request, utilisateur);
    }

    /**
     * Approbation / rejet — réservé au conducteur de travaux (et à
     * l'encadrement). Body attendu : {"statut": "valide" | "rejete" |
     * "enAttenteValidation" | "brouillon"}.
     */
    @PreAuthorize("hasAuthority('RAPPORTS_VALIDER')")
    @PatchMapping("/rapports/{id}/validation")
    public RapportJournalierDto valider(@PathVariable Long id, @RequestBody Map<String, String> body) {
        StatutValidationRapport statut = EnumMapper.statutValidationFromDart(body.get("statut"));
        return rapportService.valider(id, statut);
    }

    @PreAuthorize("hasAuthority('RAPPORTS_CREER')")
    @DeleteMapping("/rapports/{id}")
    public ResponseEntity<Void> supprimer(
            @PathVariable Long id,
            @AuthenticationPrincipal AuthenticatedUser utilisateur
    ) {
        rapportService.supprimer(id, utilisateur);
        return ResponseEntity.noContent().build();
    }
}
