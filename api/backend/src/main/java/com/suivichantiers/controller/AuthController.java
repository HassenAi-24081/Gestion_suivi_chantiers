package com.suivichantiers.controller;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.ForgotPasswordRequest;
import com.suivichantiers.dto.auth.LoginRequest;
import com.suivichantiers.dto.auth.RefreshTokenRequest;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.dto.auth.ResetPasswordRequest;
import com.suivichantiers.dto.auth.VerifyResetCodeRequest;
import com.suivichantiers.dto.auth.VerifyResetCodeResponse;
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
     * Échange un jeton de rafraîchissement (encore valide) contre un
     * nouvel access token — appelé automatiquement par Flutter dès qu'une
     * requête échoue en 401 pour cause d'access token expiré, de façon
     * transparente pour l'utilisateur (connexion automatique, voir
     * ApiClient côté Flutter). Route publique (pas de Bearer requis) : le
     * secret ici est le refreshToken du corps de la requête, pas l'en-tête
     * Authorization, qui peut justement être expiré à ce stade.
     */
    @PostMapping("/refresh")
    public ResponseEntity<AuthResponse> rafraichir(@Valid @RequestBody RefreshTokenRequest request) {
        return ResponseEntity.ok(authService.rafraichir(request));
    }

    /**
     * Déconnexion serveur : révoque le jeton de rafraîchissement fourni
     * pour qu'il ne puisse plus être échangé contre de nouveaux access
     * tokens. Répond toujours 200 (voir AuthService#deconnecter) — Flutter
     * efface sa session locale (SessionService) dans tous les cas.
     */
    @PostMapping("/logout")
    public ResponseEntity<Void> deconnecter(@Valid @RequestBody RefreshTokenRequest request) {
        authService.deconnecter(request);
        return ResponseEntity.ok().build();
    }

    /**
     * Étape 1/3 de l'écran « Mot de passe oublié » — écran dédié à la
     * seule saisie de l'email. Vérifie que l'adresse correspond bien à un
     * compte existant AVANT d'envoyer quoi que ce soit ; répond 404 (voir
     * AuthService#demanderReinitialisation) si ce n'est pas le cas, pour
     * que l'écran puisse informer l'utilisateur immédiatement plutôt que
     * de le laisser attendre un email qui ne viendra jamais.
     *
     * NOTE DE SÉCURITÉ : ce comportement expose délibérément (sur demande
     * produit explicite) qu'une adresse email est enregistrée ou non, ce
     * qui permet à un tiers d'énumérer les comptes existants un par un. Si
     * ce risque devient inacceptable, la mitigation standard consiste à
     * répondre 200 dans tous les cas et à ne renseigner l'utilisateur
     * qu'via le contenu de sa boîte mail (« si ce compte existe, un code a
     * été envoyé ») — c'était le comportement précédent de cette route.
     */
    @PostMapping("/mot-de-passe-oublie")
    public ResponseEntity<Void> motDePasseOublie(@Valid @RequestBody ForgotPasswordRequest request) {
        authService.demanderReinitialisation(request);
        return ResponseEntity.ok().build();
    }

    /**
     * Étape 2/3 — écran dédié « Code de vérification », séparé de l'écran
     * de saisie du nouveau mot de passe. Vérifie le code à 6 chiffres et,
     * seulement s'il est valide, délivre un resetToken à courte durée de
     * vie (10 min, usage unique) que le client transmettra à l'étape 3 —
     * voir PasswordResetTokenService. Le code lui-même est invalidé ici et
     * ne peut donc plus servir une seconde fois.
     */
    @PostMapping("/verifier-code-reinitialisation")
    public ResponseEntity<VerifyResetCodeResponse> verifierCodeReinitialisation(
            @Valid @RequestBody VerifyResetCodeRequest request) {
        return ResponseEntity.ok(authService.verifierCodeReinitialisation(request));
    }

    /**
     * Étape 3/3 — écran dédié « Nouveau mot de passe ». Ne prend plus que
     * le resetToken obtenu à l'étape 2 et le nouveau mot de passe : plus
     * besoin de re-transmettre l'email ni le code, qui ont déjà été
     * consommés à l'étape précédente.
     */
    @PostMapping("/reinitialiser-mot-de-passe")
    public ResponseEntity<Void> reinitialiserMotDePasse(@Valid @RequestBody ResetPasswordRequest request) {
        authService.reinitialiserMotDePasse(request);
        return ResponseEntity.ok().build();
    }
}
