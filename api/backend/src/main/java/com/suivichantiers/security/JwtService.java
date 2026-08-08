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
 * Émission et vérification des jetons JWT (§16.1 du rapport de stage).
 * Le jeton porte l'identifiant utilisateur, son rôle et l'identifiant de
 * son entreprise en claims, afin que {@link JwtAuthenticationFilter} n'ait
 * besoin que d'une seule lecture en base par requête pour reconstituer les
 * autorisations (permissions) à jour.
 */
@Component
public class JwtService {

    private final SecretKey key;
    private final long accessTokenExpirationMs;

    public JwtService(
            @Value("${jwt.secret}") String secret,
            @Value("${jwt.access-token-expiration-ms}") long accessTokenExpirationMs
    ) {
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.accessTokenExpirationMs = accessTokenExpirationMs;
    }

    public String genererToken(Long utilisateurId, String email, String role) {
        Date maintenant = new Date();
        Date expiration = new Date(maintenant.getTime() + accessTokenExpirationMs);

        return Jwts.builder()
                .subject(email)
                .claim("uid", utilisateurId)
                .claim("role", role)
                .issuedAt(maintenant)
                .expiration(expiration)
                .signWith(key)
                .compact();
    }

    /** @return les claims du jeton si sa signature et son expiration sont valides, sinon empty. */
    public Claims verifierEtExtraire(String token) {
        try {
            return Jwts.parser()
                    .verifyWith(key)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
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
