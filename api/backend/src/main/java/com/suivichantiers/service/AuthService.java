package com.suivichantiers.service;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.ForgotPasswordRequest;
import com.suivichantiers.dto.auth.LoginRequest;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.dto.auth.ResetPasswordRequest;
import com.suivichantiers.exception.AuthException;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.JwtService;
import com.suivichantiers.util.EnumMapper;

import io.micrometer.common.lang.NonNull;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDateTime;

/**
 * Inscription et connexion. Les mots de passe ne sont jamais stockés ni
 * comparés en clair : ils sont hachés avec bcrypt (§13.3/§16.3) via
 * {@link PasswordEncoder}. Une connexion réussie délivre un jeton JWT
 * (§16.1) que le client doit renvoyer dans l'en-tête Authorization de
 * chaque requête suivante — voir security.JwtAuthenticationFilter.
 *
 * inscrire() est le point d'entrée PUBLIC (app mobile + web classique) et
 * refuse explicitement la création d'un SUPER_ADMIN — voir
 * inscrireSuperAdmin(), réservé à AdminAuthController (interface
 * d'administration web uniquement, protégée par @PreAuthorize).
 */
@Service
public class AuthService {

    /** Durée de validité du code de réinitialisation (§ écran Mot de passe oublié). */
    private static final int DUREE_VALIDITE_CODE_MINUTES = 15;
    private static final SecureRandom RANDOM = new SecureRandom();

    private final UtilisateurRepository utilisateurRepository;
    private final UtilisateurService utilisateurService;
    private final EntrepriseRepository entrepriseRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final EmailService emailService;

    public AuthService(UtilisateurRepository utilisateurRepository,
            UtilisateurService utilisateurService,
            EntrepriseRepository entrepriseRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            EmailService emailService) {
        this.utilisateurRepository = utilisateurRepository;
        this.utilisateurService = utilisateurService;
        this.entrepriseRepository = entrepriseRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.emailService = emailService;
    }

    @Transactional
    public AuthResponse inscrire(RegisterRequest request) {
        RoleType role = EnumMapper.roleFromDart(request.role());

        if (role == RoleType.SUPER_ADMIN) {
            throw new AuthException(
                    "Le rôle Super Admin ne peut pas être créé via cette route publique ; " +
                            "utilisez l'interface d'administration web dédiée.");
        }
        if (role == RoleType.ADMIN_ENTREPRISE) {
            // Isolation multi-entreprise : un Admin Entreprise a accès à
            // TOUTES les données de son entreprise (utilisateurs, budgets,
            // etc.). Le laisser se créer lui-même via cette route publique
            // en fournissant n'importe quel entrepriseId permettrait à
            // quiconque de prendre le contrôle administratif d'une
            // entreprise tierce. Ce rôle n'est donc créé qu'à la validation
            // d'une demande de création d'entreprise (voir
            // DemandeEntrepriseService), jamais par auto-inscription.
            throw new AuthException(
                    "Le rôle Admin Entreprise ne peut pas être créé via cette route publique ; " +
                            "il est attribué automatiquement lors de la validation d'une demande de création " +
                            "d'entreprise.");
        }

        Utilisateur u = construire(request, role);
        Utilisateur enregistre = utilisateurRepository.save(u);
        return emettreReponse(enregistre);
    }

    /**
     * Création d'un Super Admin. Route réservée par
     * {@code @PreAuthorize("hasAuthority('PLATEFORME_GERER')")} sur
     * AdminAuthController : seul un Super Admin déjà authentifié peut en
     * créer un autre. Le tout premier compte Super Admin doit être créé
     * hors API (ex. script de seed / insertion directe en base).
     */
    @Transactional
    public AuthResponse inscrireSuperAdmin(RegisterRequest request) {
        if (utilisateurRepository.existsByEmail(request.email())) {
            throw new AuthException("Un compte existe déjà avec cet email");
        }
        Utilisateur u = new Utilisateur();
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        u.setMotDePasse(passwordEncoder.encode(request.motDePasse()));
        u.setRole(utilisateurService.trouverOuCreerRole(RoleType.SUPER_ADMIN));
        u.setEntreprise(null);
        u.setActif(true);

        Utilisateur enregistre = utilisateurRepository.save(u);
        return emettreReponse(enregistre);
    }

    private Utilisateur construire(RegisterRequest request, RoleType role) {
        if (utilisateurRepository.existsByEmail(request.email())) {
            throw new AuthException("Un compte existe déjà avec cet email");
        }

        Utilisateur u = new Utilisateur();
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        u.setMotDePasse(passwordEncoder.encode(request.motDePasse()));
        u.setRole(utilisateurService.trouverOuCreerRole(role));

        // Tous les rôles hors SUPER_ADMIN sont rattachés à une entreprise.
        if (request.entrepriseId() == null || request.entrepriseId().isBlank()) {
            throw new BadRequestException("entrepriseId est obligatoire pour ce rôle");
        }
        Entreprise entreprise = entrepriseRepository.findById(Long.valueOf(request.entrepriseId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", request.entrepriseId()));
        u.setEntreprise(entreprise);

        u.setActif(true);
        return u;
    }

    @Transactional(readOnly = true)
    public AuthResponse connecter(LoginRequest request) {
        Utilisateur u = utilisateurRepository.findByEmail(request.email())
                .orElseThrow(() -> new AuthException("Email ou mot de passe incorrect"));

        if (!u.isActif()) {
            throw new AuthException("Ce compte a été désactivé");
        }
        if (!passwordEncoder.matches(request.motDePasse(), u.getMotDePasse())) {
            throw new AuthException("Email ou mot de passe incorrect");
        }

        return emettreReponse(u);
    }

    /**
     * Étape 1 : génère un code à 6 chiffres, le hache (jamais stocké en
     * clair — même logique que le mot de passe, §16.3) et le fait envoyer
     * via {@link EmailService}. Répond toujours avec succès que l'email
     * corresponde ou non à un compte, pour ne pas permettre à un tiers de
     * vérifier par ce biais quels emails sont inscrits (énumération de
     * comptes).
     */
    @Transactional
    public void demanderReinitialisation(ForgotPasswordRequest request) {
        utilisateurRepository.findByEmail(request.email()).ifPresent(u -> {
            String code = genererCode();
            u.setResetCodeHash(passwordEncoder.encode(code));
            u.setResetCodeExpiration(LocalDateTime.now().plusMinutes(DUREE_VALIDITE_CODE_MINUTES));
            utilisateurRepository.save(u);
            emailService.envoyerCodeReinitialisation(u.getEmail(), code, DUREE_VALIDITE_CODE_MINUTES);
        });
    }

    /**
     * Étape 2 : vérifie le code (haché, comparé via {@link PasswordEncoder},
     * et sa date d'expiration) puis remplace le mot de passe. Le code est
     * systématiquement invalidé après usage. Note de sécurité : ce projet
     * ne limite pas le nombre de tentatives (pas d'infrastructure de
     * rate-limiting) — à ajouter avant mise en production pour empêcher
     * un brute-force du code à 6 chiffres.
     */
    @Transactional
    public void reinitialiserMotDePasse(ResetPasswordRequest request) {
        Utilisateur u = utilisateurRepository.findByEmail(request.email())
                .orElseThrow(() -> new BadRequestException("Code invalide ou expiré"));

        boolean codeValide = u.getResetCodeHash() != null
                && u.getResetCodeExpiration() != null
                && u.getResetCodeExpiration().isAfter(LocalDateTime.now())
                && passwordEncoder.matches(request.code(), u.getResetCodeHash());

        if (!codeValide) {
            throw new BadRequestException("Code invalide ou expiré");
        }

        u.setMotDePasse(passwordEncoder.encode(request.nouveauMotDePasse()));
        u.setResetCodeHash(null);
        u.setResetCodeExpiration(null);
        utilisateurRepository.save(u);
    }

    private String genererCode() {
        int code = 100000 + RANDOM.nextInt(900000); // 6 chiffres, jamais de zéro en tête ambigu
        return String.valueOf(code);
    }

    private AuthResponse emettreReponse(@NonNull Utilisateur u) {
        String token = jwtService.genererToken(u.getId(), u.getEmail(), u.getRole().getNom().name());
        return AuthResponse.of(DtoMapper.toDto(u), token);
    }
}
