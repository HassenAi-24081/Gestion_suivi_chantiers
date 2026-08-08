package com.suivichantiers.controller;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.ForgotPasswordRequest;
import com.suivichantiers.dto.auth.LoginRequest;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.dto.auth.ResetPasswordRequest;
import com.suivichantiers.service.AuthService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> inscrire(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(authService.inscrire(request));
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> connecter(@Valid @RequestBody LoginRequest request) {
        return ResponseEntity.ok(authService.connecter(request));
    }

    /**
     * Étape 1 de l'écran « Mot de passe oublié » : envoie un code à 6
     * chiffres (valide 15 minutes) à l'adresse fournie — voir
     * PasswordResetNotifier. Répond toujours 200 même si l'email est
     * inconnu, pour ne pas exposer quels comptes existent.
     */
    @PostMapping("/mot-de-passe-oublie")
    public ResponseEntity<Void> motDePasseOublie(@Valid @RequestBody ForgotPasswordRequest request) {
        authService.demanderReinitialisation(request);
        return ResponseEntity.ok().build();
    }

    /** Étape 2 : code + nouveau mot de passe. */
    @PostMapping("/reinitialiser-mot-de-passe")
    public ResponseEntity<Void> reinitialiserMotDePasse(@Valid @RequestBody ResetPasswordRequest request) {
        authService.reinitialiserMotDePasse(request);
        return ResponseEntity.ok().build();
    }
}
