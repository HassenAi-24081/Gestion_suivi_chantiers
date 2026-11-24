package com.suivichantiers.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Jeton de réinitialisation de mot de passe — émis UNIQUEMENT après
 * vérification réussie du code à 6 chiffres reçu par email (voir
 * AuthService#verifierCodeReinitialisation), et consommé par
 * AuthService#reinitialiserMotDePasse pour poser le nouveau mot de passe.
 *
 * Sépare volontairement « écran Code de vérification » et « écran
 * Nouveau mot de passe » (§ sécurité) : une fois le code vérifié, l'écran
 * de saisie du nouveau mot de passe n'a plus besoin de re-manipuler le
 * code (qui est immédiatement invalidé, voir Utilisateur#resetCodeHash) ni
 * l'email — seule la possession de ce jeton, à durée de vie courte et à
 * usage unique, prouve que l'étape de vérification a réussi.
 *
 * Même choix de conception que {@link RefreshToken} : valeur brute
 * aléatoire (256 bits) renvoyée UNE SEULE FOIS au client, seule son
 * empreinte SHA-256 est persistée ({@link #tokenHash}).
 */
@Entity
@Table(name = "password_reset_tokens")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class PasswordResetToken {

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
     * Usage unique : consommé (mis à {@code true}) dès que
     * reinitialiserMotDePasse() l'utilise avec succès, ou si un nouveau
     * cycle « mot de passe oublié » est redemandé entre-temps — un jeton
     * déjà utilisé/périmé qui serait rejoué (ex. lien ouvert deux fois)
     * est donc systématiquement rejeté.
     */
    @Column(nullable = false)
    private boolean utilise = false;

    @Column(name = "date_creation", nullable = false, updatable = false)
    private LocalDateTime dateCreation = LocalDateTime.now();
}
