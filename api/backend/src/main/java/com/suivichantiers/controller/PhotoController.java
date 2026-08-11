package com.suivichantiers.controller;

import com.suivichantiers.dto.PhotoDto;
import com.suivichantiers.dto.PhotoRequest;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.PhotoService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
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
    public List<PhotoDto> listerParChantier(@PathVariable Long chantierId,
                                             @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return photoService.listerParChantier(chantierId, utilisateur);
    }

    @PreAuthorize("hasAuthority('CHANTIERS_CONSULTER')")
    @GetMapping("/photos/{id}")
    public PhotoDto obtenir(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return photoService.obtenirParId(id, utilisateur);
    }

    @PreAuthorize("hasAuthority('PHOTOS_GERER')")
    @PostMapping("/photos")
    public ResponseEntity<PhotoDto> creer(@Valid @RequestBody PhotoRequest request,
                                           @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return ResponseEntity.status(HttpStatus.CREATED).body(photoService.creer(request, utilisateur));
    }

    @PreAuthorize("hasAuthority('PHOTOS_GERER')")
    @PutMapping("/photos/{id}")
    public PhotoDto mettreAJour(@PathVariable Long id, @Valid @RequestBody PhotoRequest request,
                                 @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return photoService.mettreAJour(id, request, utilisateur);
    }

    @PreAuthorize("hasAuthority('PHOTOS_GERER')")
    @DeleteMapping("/photos/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id,
                                           @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        photoService.supprimer(id, utilisateur);
        return ResponseEntity.noContent().build();
    }
}
