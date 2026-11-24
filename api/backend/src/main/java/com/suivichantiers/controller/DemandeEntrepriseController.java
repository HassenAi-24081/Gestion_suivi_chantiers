package com.suivichantiers.controller;

import com.suivichantiers.dto.DemandeEntrepriseDto;
import com.suivichantiers.dto.DemandeEntrepriseRequest;
import com.suivichantiers.service.DemandeEntrepriseService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Dépôt public d'une demande de création d'entreprise, avec document
 * justificatif. La demande démarre au statut EN_ATTENTE ; son approbation
 * (qui crée l'Entreprise et le compte ADMIN_ENTREPRISE) ou son rejet sont
 * réservés au Super Admin — voir AdminDemandeEntrepriseController.
 */
@RestController
@RequestMapping("/api/demandes-entreprise")
public class DemandeEntrepriseController {

    private final DemandeEntrepriseService demandeEntrepriseService;

    public DemandeEntrepriseController(DemandeEntrepriseService demandeEntrepriseService) {
        this.demandeEntrepriseService = demandeEntrepriseService;
    }

    @PostMapping
    public ResponseEntity<DemandeEntrepriseDto> creer(@Valid @RequestBody DemandeEntrepriseRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(demandeEntrepriseService.creer(request));
    }
}
