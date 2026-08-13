package com.suivichantiers.service;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.ForgotPasswordRequest;
import com.suivichantiers.dto.auth.LoginRequest;
import com.suivichantiers.dto.auth.RefreshTokenRequest;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.dto.auth.ResetPasswordRequest;
import com.suivichantiers.dto.auth.VerifyResetCodeRequest;
import com.suivichantiers.dto.auth.VerifyResetCodeResponse;
import com.suivichantiers.exception.AuthException;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.RefreshToken;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.JwtService;
import com.suivichantiers.security.PasswordResetTokenService;
import com.suivichantiers.security.RefreshTokenService;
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
    private final RefreshTokenService refreshTokenService;
    private final PasswordResetTokenService passwordResetTokenService;
    private final EmailService emailService;

    public AuthService(UtilisateurRepository utilisateurRepository,
            UtilisateurService utilisateurService,
            EntrepriseRepository entrepriseRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            RefreshTokenService refreshTokenService,
            PasswordResetTokenService passwordResetTokenService,
            EmailService emailService) {
        this.utilisateurRepository = utilisateurRepository;
        this.utilisateurService = utilisateurService;
        this.entrepriseRepository = entrepriseRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.refreshTokenService = refreshTokenService;
        this.passwordResetTokenService = passwordResetTokenService;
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

    /**
     * NOTE : pas readOnly malgré la lecture initiale — emettreReponse()
     * appelle refreshTokenService.creer(), qui INSERT une nouvelle ligne
     * dans refresh_tokens (§16.1). Cet appel rejoint la transaction
     * courante (propagation REQUIRED par défaut) ; si celle-ci était
     * readOnly, Postgres rejette l'INSERT au niveau de la connexion JDBC
     * ("cannot execute INSERT in a read-only transaction"), ce qui faisait
     * échouer TOUTE connexion réussie.
     */
    @Transactional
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
     * Étape 1/3 — écran dédié à la saisie de l'email. Vérifie D'ABORD que
     * l'adresse correspond à un compte existant (§ exigence produit :
     * « Verify that the email already exists... only send the code if
     * registered ») ; lève {@link ResourceNotFoundException} (-> 404)
     * sinon, pour que l'écran informe l'utilisateur immédiatement — voir
     * la note de sécurité sur le compromis vie privée / UX dans
     * AuthController#motDePasseOublie.
     *
     * Si l'email est bien enregistré : génère un code à 6 chiffres, le
     * hache (jamais stocké en clair — même logique que le mot de passe,
     * §16.3) et le fait envoyer via {@link EmailService}.
     */
    @Transactional
    public void demanderReinitialisation(ForgotPasswordRequest request) {
        Utilisateur u = utilisateurRepository.findByEmail(request.email())
                .orElseThrow(() -> new ResourceNotFoundException(
                        "Aucun compte n'est associé à cette adresse email"));

        String code = genererCode();
        u.setResetCodeHash(passwordEncoder.encode(code));
        u.setResetCodeExpiration(LocalDateTime.now().plusMinutes(DUREE_VALIDITE_CODE_MINUTES));
        utilisateurRepository.save(u);
        emailService.envoyerCodeReinitialisation(u.getEmail(), code, DUREE_VALIDITE_CODE_MINUTES);
    }

    /**
     * Étape 2/3 — écran dédié « Code de vérification », désormais séparé
     * de la saisie du nouveau mot de passe (§ sécurité). Vérifie le code
     * (haché, comparé via {@link PasswordEncoder}, et sa date
     * d'expiration) SANS toucher au mot de passe, l'invalide
     * immédiatement (usage unique — il ne peut plus servir une seconde
     * fois même en cas d'échec de l'étape 3), puis délivre un resetToken
     * à courte durée de vie que l'écran suivant utilisera à sa place.
     *
     * Note de sécurité : ce projet ne limite pas le nombre de tentatives
     * (pas d'infrastructure de rate-limiting) — à ajouter avant mise en
     * production pour empêcher un brute-force du code à 6 chiffres.
     */
    @Transactional
    public VerifyResetCodeResponse verifierCodeReinitialisation(VerifyResetCodeRequest request) {
        Utilisateur u = utilisateurRepository.findByEmail(request.email())
                .orElseThrow(() -> new BadRequestException("Code invalide ou expiré"));

        boolean codeValide = u.getResetCodeHash() != null
                && u.getResetCodeExpiration() != null
                && u.getResetCodeExpiration().isAfter(LocalDateTime.now())
                && passwordEncoder.matches(request.code(), u.getResetCodeHash());

        if (!codeValide) {
            throw new BadRequestException("Code invalide ou expiré");
        }

        // Le code ne sert qu'une fois, qu'il débouche ou non sur un
        // changement de mot de passe effectif.
        u.setResetCodeHash(null);
        u.setResetCodeExpiration(null);
        utilisateurRepository.save(u);

        String resetToken = passwordResetTokenService.creer(u);
        return new VerifyResetCodeResponse(resetToken);
    }

    /**
     * Étape 3/3 — écran dédié « Nouveau mot de passe ». Ne prend plus que
     * le resetToken délivré à l'étape 2 : sa validation (existence,
     * non-expiré, non déjà consommé) suffit à identifier l'utilisateur,
     * sans repasser par l'email ni le code — voir
     * PasswordResetTokenService#validerEtConsommer.
     */
    @Transactional
    public void reinitialiserMotDePasse(ResetPasswordRequest request) {
        Utilisateur u = passwordResetTokenService.validerEtConsommer(request.resetToken());

        u.setMotDePasse(passwordEncoder.encode(request.nouveauMotDePasse()));
        utilisateurRepository.save(u);

        // Un mot de passe compromis (raison la plus probable d'une
        // réinitialisation) peut avoir été accompagné d'un vol de session :
        // on invalide donc toutes les sessions actives (jetons de
        // rafraîchissement) plutôt que de laisser d'anciens appareils
        // connectés indéfiniment sur l'ancien mot de passe.
        refreshTokenService.revoquerToutPourUtilisateur(u.getId());
    }

    /**
     * Échange un jeton de rafraîchissement valide contre un nouvel access
     * token — voir AuthController#rafraichir. Le jeton de rafraîchissement
     * est tourné (révoqué + remplacé) à chaque appel (§ RefreshTokenService).
     * Lève {@link AuthException} (-> 401) si le jeton est invalide, expiré,
     * révoqué, ou si le compte associé a été désactivé entre-temps — dans
     * tous ces cas, Flutter doit rediriger vers l'écran de connexion.
     */
    @Transactional
    public AuthResponse rafraichir(RefreshTokenRequest request) {
        RefreshToken jeton = refreshTokenService.valider(request.refreshToken());
        Utilisateur u = jeton.getUtilisateur();

        if (!u.isActif()) {
            throw new AuthException("Ce compte a été désactivé");
        }

        String nouveauRefreshToken = refreshTokenService.faireTourner(jeton);
        String nouvelAccessToken = jwtService.genererAccessToken(u.getId(), u.getEmail(), u.getRole().getNom().name());
        return AuthResponse.of(DtoMapper.toDto(u), nouvelAccessToken, nouveauRefreshToken);
    }

    /**
     * Déconnexion : révoque le jeton de rafraîchissement fourni, pour que
     * l'appareil ne puisse plus l'échanger contre de nouveaux access
     * tokens même s'il en gardait une copie. Toujours silencieusement
     * réussie (voir RefreshTokenService#revoquer) : Flutter efface sa
     * session locale dans tous les cas, y compris si le jeton était déjà
     * expiré ou invalide.
     */
    @Transactional
    public void deconnecter(RefreshTokenRequest request) {
        refreshTokenService.revoquer(request.refreshToken());
    }

    private String genererCode() {
        int code = 100000 + RANDOM.nextInt(900000); // 6 chiffres, jamais de zéro en tête ambigu
        return String.valueOf(code);
    }

    private AuthResponse emettreReponse(@NonNull Utilisateur u) {
        String accessToken = jwtService.genererAccessToken(u.getId(), u.getEmail(), u.getRole().getNom().name());
        String refreshToken = refreshTokenService.creer(u);
        return AuthResponse.of(DtoMapper.toDto(u), accessToken, refreshToken);
    }
}
