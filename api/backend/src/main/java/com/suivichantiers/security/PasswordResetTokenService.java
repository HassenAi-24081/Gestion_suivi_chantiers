package com.suivichantiers.security;

import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.model.PasswordResetToken;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.repository.PasswordResetTokenRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;

/**
 * Émission et consommation des jetons de réinitialisation de mot de passe
 * (§ écran Mot de passe oublié). Voir {@link PasswordResetToken} pour le
 * choix de conception — même principe que {@link RefreshTokenService}
 * (jeton opaque, haché en base, jamais stocké/journalisé en clair).
 */
@Component
public class PasswordResetTokenService {

    private static final SecureRandom RANDOM = new SecureRandom();
    private static final int TAILLE_JETON_OCTETS = 32; // 256 bits d'aléa

    /** Fenêtre volontairement courte : ce jeton ne fait que relier deux écrans d'un même parcours. */
    private static final int DUREE_VALIDITE_MINUTES = 10;

    private final PasswordResetTokenRepository passwordResetTokenRepository;

    public PasswordResetTokenService(PasswordResetTokenRepository passwordResetTokenRepository) {
        this.passwordResetTokenRepository = passwordResetTokenRepository;
    }

    /**
     * Émet un nouveau jeton pour {@code utilisateur}, après invalidation de
     * tout jeton précédent encore actif (au cas où l'utilisateur aurait
     * recommencé le parcours « mot de passe oublié » sans finir le
     * précédent). Retourne la valeur BRUTE, à renvoyer une seule fois au
     * client — seule son empreinte est conservée en base.
     */
    @Transactional
    public String creer(Utilisateur utilisateur) {
        passwordResetTokenRepository.invaliderTousPourUtilisateur(utilisateur.getId());

        String brut = genererValeurAleatoire();

        PasswordResetToken jeton = new PasswordResetToken();
        jeton.setUtilisateur(utilisateur);
        jeton.setTokenHash(hacher(brut));
        jeton.setDateExpiration(LocalDateTime.now().plusMinutes(DUREE_VALIDITE_MINUTES));
        passwordResetTokenRepository.save(jeton);

        return brut;
    }

    /**
     * Valide puis CONSOMME immédiatement le jeton (usage unique) : doit
     * exister, ne pas être déjà utilisé et ne pas être expiré. Lève
     * {@link BadRequestException} (-> 400) dans tous les autres cas.
     * Consommer le jeton dès la validation (plutôt qu'après la mise à jour
     * du mot de passe) empêche deux requêtes concurrentes de rejouer le
     * même jeton pendant la fenêtre de traitement.
     */
    @Transactional
    public Utilisateur validerEtConsommer(String brut) {
        PasswordResetToken jeton = passwordResetTokenRepository.findByTokenHash(hacher(brut))
                .orElseThrow(() -> new BadRequestException("Lien de réinitialisation invalide ou expiré"));

        if (jeton.isUtilise() || jeton.getDateExpiration().isBefore(LocalDateTime.now())) {
            throw new BadRequestException("Lien de réinitialisation invalide ou expiré");
        }

        jeton.setUtilise(true);
        passwordResetTokenRepository.save(jeton);

        return jeton.getUtilisateur();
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
            throw new IllegalStateException("SHA-256 indisponible", e);
        }
    }
}
