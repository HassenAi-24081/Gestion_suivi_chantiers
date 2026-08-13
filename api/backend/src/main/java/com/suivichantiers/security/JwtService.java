package com.suivichantiers.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

/**
 * Émission et vérification des access tokens JWT (§16.1 du rapport de
 * stage). Le jeton porte l'identifiant utilisateur, son rôle et un claim
 * {@code type=access}, afin que {@link JwtAuthenticationFilter} n'ait
 * besoin que d'une seule lecture en base par requête pour reconstituer les
 * autorisations (permissions) à jour, et rejette explicitement tout jeton
 * qui ne serait pas un access token (défense en profondeur : le jeton de
 * rafraîchissement — voir {@link RefreshTokenService} — n'est de toute
 * façon pas un JWT, mais ce claim protège aussi contre une éventuelle
 * évolution future qui en ferait un).
 *
 * Un jeton expiré ou dont la signature ne correspond pas est REJETÉ par
 * {@link #verifierEtExtraire} (retourne {@code null} plutôt que de lever
 * une exception non maîtrisée) — c'est ce mécanisme, appliqué à CHAQUE
 * requête protégée par {@link JwtAuthenticationFilter}, qui garantit
 * qu'un jeton expiré ne donne jamais accès à l'API (HTTP 401).
 */
@Component
public class JwtService {

    private static final String CLAIM_TYPE = "type";
    private static final String TYPE_ACCESS = "access";

    private final SecretKey key;
    private final long accessTokenExpirationMs;

    public JwtService(
            @Value("${jwt.secret}") String secret,
            @Value("${jwt.access-token-expiration-ms}") long accessTokenExpirationMs
    ) {
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.accessTokenExpirationMs = accessTokenExpirationMs;
    }

    /** Génère un access token de courte durée de vie ({@code jwt.access-token-expiration-ms}, 1h par défaut). */
    public String genererAccessToken(Long utilisateurId, String email, String role) {
        Date maintenant = new Date();
        Date expiration = new Date(maintenant.getTime() + accessTokenExpirationMs);

        return Jwts.builder()
                .subject(email)
                .claim("uid", utilisateurId)
                .claim("role", role)
                .claim(CLAIM_TYPE, TYPE_ACCESS)
                .issuedAt(maintenant)
                .expiration(expiration)
                .signWith(key)
                .compact();
    }

    /**
     * Vérifie la signature ET l'expiration ({@code exp}) du jeton — la
     * bibliothèque jjwt lève {@code ExpiredJwtException} (sous-classe de
     * {@link JwtException}) dès que la date d'expiration est dépassée, et
     * {@code SignatureException}/{@code MalformedJwtException} si la
     * signature ou le format sont invalides ; les deux cas sont traités
     * ici de façon uniforme.
     *
     * @return les claims du jeton s'il est valide (signature + expiration
     *         + claim {@code type=access}), sinon {@code null}.
     */
    public Claims verifierEtExtraire(String token) {
        try {
            Claims claims = Jwts.parser()
                    .verifyWith(key)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
            if (!TYPE_ACCESS.equals(claims.get(CLAIM_TYPE, String.class))) {
                return null;
            }
            return claims;
        } catch (JwtException | IllegalArgumentException e) {
            return null;
        }
    }

    public Long extraireUtilisateurId(Claims claims) {
        Object uid = claims.get("uid");
        if (uid instanceof Integer i) return i.longValue();
        if (uid instanceof Long l) return l;
        return Long.valueOf(String.valueOf(uid));
    }
}
