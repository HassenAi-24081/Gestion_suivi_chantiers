package com.suivichantiers.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Jeton de rafraîchissement (§16.1) : permet à Flutter d'obtenir un nouvel
 * access token JWT sans redemander les identifiants, tant que la session
 * "connexion automatique" reste valide (voir SplashScreen côté client).
 *
 * Choix de conception : le jeton lui-même est une valeur aléatoire opaque
 * (jamais un second JWT) et n'est JAMAIS stocké en clair — seule son
 * empreinte SHA-256 ({@link #tokenHash}) est persistée, sur le même
 * principe que le hachage des mots de passe (§13.3). Un simple SHA-256
 * (plutôt que bcrypt) suffit ici : contrairement à un mot de passe choisi
 * par un humain (faible entropie, vulnérable au brute-force hors ligne),
 * ce jeton est généré côté serveur avec 256 bits d'aléa — et le hachage
 * simple permet une recherche directe en base par égalité (nécessaire pour
 * retrouver le jeton présenté par le client), ce que bcrypt ne permet pas.
 *
 * Stocker ce jeton en base (plutôt que de faire confiance à un second JWT
 * auto-porteur) est ce qui rend la révocation possible : c'est cette
 * table, et elle seule, qui fait foi pour décider qu'une session est
 * toujours active — voir RefreshTokenService#valider/revoquer et
 * AuthService#deconnecter.
 */
@Entity
@Table(name = "refresh_tokens")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class RefreshToken {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "utilisateur_id", nullable = false)
    private Utilisateur utilisateur;

    @Column(name = "token_hash", nullable = false, unique = true, length = 64)
    private String tokenHash;

    @Column(name = "date_expiration", nullable = false)
    private LocalDateTime dateExpiration;

    /**
     * Rotation (§ RefreshTokenService#faireTourner) : chaque utilisation du
     * jeton pour obtenir un nouvel access token le révoque immédiatement et
     * en émet un nouveau. Un jeton révoqué qui est malgré tout présenté à
     * nouveau (rejeu, ex. jeton volé) est donc systématiquement rejeté.
     */
    @Column(nullable = false)
    private boolean revoque = false;

    @Column(name = "date_creation", nullable = false, updatable = false)
    private LocalDateTime dateCreation = LocalDateTime.now();
}
