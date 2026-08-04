package com.suivichantiers.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.Map;
import java.util.function.Function;

/**
 * Génération et validation des jetons JWT (§13.3 du document de conception).
 * Le jeton porte l'email (subject), l'id utilisateur et le rôle en claims,
 * pour éviter un aller-retour base à chaque requête authentifiée.
 */
@Service
public class JwtService {

    private final SecretKey secretKey;
    private final long expirationMillis;

    public JwtService(
            @Value("${app.jwt.secret}") String secret,
            @Value("${app.jwt.expiration-minutes:60}") long expirationMinutes
    ) {
        // La clé doit faire au moins 256 bits pour HS256 ; on complète si le
        // secret configuré est trop court (pratique en dev), à ne jamais faire
        // en production avec un secret faible.
        byte[] keyBytes = secret.getBytes(StandardCharsets.UTF_8);
        if (keyBytes.length < 32) {
            byte[] padded = new byte[32];
            System.arraycopy(keyBytes, 0, padded, 0, Math.min(keyBytes.length, 32));
            keyBytes = padded;
        }
        this.secretKey = Keys.hmacShaKeyFor(keyBytes);
        this.expirationMillis = expirationMinutes * 60 * 1000;
    }

    public String genererToken(String email, Long utilisateurId, String role) {
        Date maintenant = new Date();
        Date expiration = new Date(maintenant.getTime() + expirationMillis);
        return Jwts.builder()
                .subject(email)
                .claims(Map.of("uid", utilisateurId, "role", role))
                .issuedAt(maintenant)
                .expiration(expiration)
                .signWith(secretKey)
                .compact();
    }

    public String extraireEmail(String token) {
        return extraireClaim(token, Claims::getSubject);
    }

    public boolean tokenValide(String token, String email) {
        final String emailToken = extraireEmail(token);
        return emailToken.equals(email) && !tokenExpire(token);
    }

    private boolean tokenExpire(String token) {
        return extraireClaim(token, Claims::getExpiration).before(new Date());
    }

    private <T> T extraireClaim(String token, Function<Claims, T> resolver) {
        Claims claims = Jwts.parser().verifyWith(secretKey).build()
                .parseSignedClaims(token).getPayload();
        return resolver.apply(claims);
    }
}
