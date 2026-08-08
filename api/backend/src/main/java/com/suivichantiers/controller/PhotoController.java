package com.suivichantiers.controller;

import com.suivichantiers.dto.PhotoDto;
import com.suivichantiers.dto.PhotoRequest;
import com.suivichantiers.service.PhotoService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api")
public class PhotoController {

    private final PhotoService photoService;

    public PhotoController(PhotoService photoService) {
        this.photoService = photoService;
    }

    @PreAuthorize("hasAuthority('CHANTIERS_CONSULTER')")
    @GetMapping("/chantiers/{chantierId}/photos")
    public List<PhotoDto> listerParChantier(@PathVariable Long chantierId) {
        return photoService.listerParChantier(chantierId);
    }

    @PreAuthorize("hasAuthority('CHANTIERS_CONSULTER')")
    @GetMapping("/photos/{id}")
    public PhotoDto obtenir(@PathVariable Long id) {
        return photoService.obtenirParId(id);
    }

    @PreAuthorize("hasAuthority('PHOTOS_GERER')")
    @PostMapping("/photos")
    public ResponseEntity<PhotoDto> creer(@Valid @RequestBody PhotoRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(photoService.creer(request));
    }

    @PreAuthorize("hasAuthority('PHOTOS_GERER')")
    @PutMapping("/photos/{id}")
    public PhotoDto mettreAJour(@PathVariable Long id, @Valid @RequestBody PhotoRequest request) {
        return photoService.mettreAJour(id, request);
    }

    @PreAuthorize("hasAuthority('PHOTOS_GERER')")
    @DeleteMapping("/photos/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id) {
        photoService.supprimer(id);
        return ResponseEntity.noContent().build();
    }
}
