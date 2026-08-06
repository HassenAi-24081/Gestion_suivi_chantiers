package com.suivichantiers.controller.admin;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.service.AuthService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * Réservé à l'interface d'administration web. Ces routes /api/admin/**
 * ne doivent JAMAIS être appelées ni exposées depuis l'application mobile —
 * c'est le seul endroit où un compte Super Admin peut être créé.
 *
 * IMPORTANT : ce projet ("no_security") ne contient pas encore de couche
 * d'authentification/autorisation (JWT, Spring Security filter chain).
 * Le cloisonnement mobile/web n'est donc, pour l'instant, garanti que par
 * le fait que le client mobile n'appelle jamais ce chemin — pas par un
 * contrôle serveur. Avant mise en production, ce contrôleur doit être
 * protégé par une authentification forte (ex. @PreAuthorize("hasRole('SUPER_ADMIN')"))
 * réservée aux comptes Super Admin déjà authentifiés.
 */
@RestController
@RequestMapping("/api/admin/auth")
public class AdminAuthController {

    private final AuthService authService;

    public AdminAuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/register-super-admin")
    public ResponseEntity<AuthResponse> inscrireSuperAdmin(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(authService.inscrireSuperAdmin(request));
    }
}
