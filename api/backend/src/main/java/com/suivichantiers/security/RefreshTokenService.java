package com.suivichantiers.security;

import com.suivichantiers.exception.AuthException;
import com.suivichantiers.model.RefreshToken;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.repository.RefreshTokenRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;

/**
 * Émission, validation et révocation des jetons de rafraîchissement
 * (§16.1). Voir {@link RefreshToken} pour le choix de conception (jeton
 * opaque haché en base, jamais un second JWT auto-porteur).
 */
@Component
public class RefreshTokenService {

    private static final SecureRandom RANDOM = new SecureRandom();
    private static final int TAILLE_JETON_OCTETS = 32; // 256 bits d'aléa

    private final RefreshTokenRepository refreshTokenRepository;
    private final long refreshTokenExpirationMs;

    public RefreshTokenService(
            RefreshTokenRepository refreshTokenRepository,
            @Value("${jwt.refresh-token-expiration-ms}") long refreshTokenExpirationMs
    ) {
        this.refreshTokenRepository = refreshTokenRepository;
        this.refreshTokenExpirationMs = refreshTokenExpirationMs;
    }

    /**
     * Émet un nouveau jeton pour {@code utilisateur}. Retourne la valeur
     * BRUTE (à renvoyer une seule fois au client, dans le corps de la
     * réponse) — seule son empreinte est conservée en base.
     */
    @Transactional
    public String creer(Utilisateur utilisateur) {
        String brut = genererValeurAleatoire();

        RefreshToken jeton = new RefreshToken();
        jeton.setUtilisateur(utilisateur);
        jeton.setTokenHash(hacher(brut));
        jeton.setDateExpiration(LocalDateTime.now().plus(Duration.ofMillis(refreshTokenExpirationMs)));
        refreshTokenRepository.save(jeton);

        return brut;
    }

    /**
     * Valide un jeton de rafraîchissement présenté par le client : doit
     * exister en base, ne pas avoir été révoqué (déconnexion, rotation
     * déjà utilisée, ou changement de mot de passe) et ne pas être expiré.
     * Lève {@link AuthException} (-> HTTP 401 via GlobalExceptionHandler)
     * dans tous les autres cas — jamais d'accès par défaut.
     */
    @Transactional(readOnly = true)
    public RefreshToken valider(String brut) {
        RefreshToken jeton = refreshTokenRepository.findByTokenHash(hacher(brut))
                .orElseThrow(() -> new AuthException("Jeton de rafraîchissement invalide"));

        if (jeton.isRevoque() || jeton.getDateExpiration().isBefore(LocalDateTime.now())) {
            throw new AuthException("Jeton de rafraîchissement invalide ou expiré");
        }
        return jeton;
    }

    /**
     * Rotation : révoque {@code ancien} et émet immédiatement un nouveau
     * jeton pour le même utilisateur. Limite la fenêtre de rejeu en cas de
     * vol du jeton, et permet de détecter une réutilisation frauduleuse
     * (un jeton déjà tourné, donc révoqué, qui est représenté échoue la
     * validation ci-dessus).
     */
    @Transactional
    public String faireTourner(RefreshToken ancien) {
        ancien.setRevoque(true);
        refreshTokenRepository.save(ancien);
        return creer(ancien.getUtilisateur());
    }

    /**
     * Déconnexion : révoque le jeton donné. Silencieux si le jeton est
     * déjà inconnu/invalide — la déconnexion côté client doit toujours
     * pouvoir aboutir (efface la session locale dans tous les cas).
     */
    @Transactional
    public void revoquer(String brut) {
        if (brut == null || brut.isBlank()) {
            return;
        }
        refreshTokenRepository.findByTokenHash(hacher(brut)).ifPresent(jeton -> {
            jeton.setRevoque(true);
            refreshTokenRepository.save(jeton);
        });
    }

    /** Révoque toutes les sessions actives d'un utilisateur (ex. réinitialisation de mot de passe). */
    @Transactional
    public void revoquerToutPourUtilisateur(Long utilisateurId) {
        refreshTokenRepository.revoquerTousPourUtilisateur(utilisateurId);
    }

    private static String genererValeurAleatoire() {
        byte[] octets = new byte[TAILLE_JETON_OCTETS];
        RANDOM.nextBytes(octets);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(octets);
    }

    private static String hacher(String valeur) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(valeur.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            // SHA-256 fait partie de toute JVM standard — ne devrait jamais arriver.
            throw new IllegalStateException("SHA-256 indisponible", e);
        }
    }
}
