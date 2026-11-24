package com.suivichantiers.controller.admin;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.service.AuthService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

/**
 * Réservé à l'interface d'administration web. Ces routes /api/admin/**
 * ne doivent JAMAIS être appelées ni exposées depuis l'application mobile —
 * c'est le seul endroit où un compte Super Admin peut être créé.
 *
 * Cette route est protégée par @PreAuthorize("hasAuthority('PLATEFORME_GERER')") :
 * seul un compte Super Admin déjà authentifié (jeton JWT valide) peut en
 * créer un autre. Le tout premier compte doit être créé hors API (script
 * de seed / insertion directe en base).
 */
@RestController
@RequestMapping("/api/admin/auth")
@PreAuthorize("hasAuthority('PLATEFORME_GERER')")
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
