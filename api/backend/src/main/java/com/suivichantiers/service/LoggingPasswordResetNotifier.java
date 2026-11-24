package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

/**
 * Implémentation par défaut : journalise le code au lieu de l'envoyer.
 * Active tant que {@code mail.enabled} n'est pas à {@code true} (voir
 * application.yml) — dès qu'un SMTP réel est configuré,
 * {@link JavaMailPasswordResetNotifier} prend le relais automatiquement,
 * sans rien changer à AuthService.
 */
@Service
@ConditionalOnProperty(name = "mail.enabled", havingValue = "false", matchIfMissing = true)
public class LoggingPasswordResetNotifier implements PasswordResetNotifier {

    private static final Logger log = LoggerFactory.getLogger(LoggingPasswordResetNotifier.class);

    @Override
    public void envoyerCode(String email, String code) {
        log.info("[Réinitialisation mot de passe] Code pour {} : {} (valide 15 minutes). " +
                "Aucun service d'e-mail/SMS n'est configuré : ce code n'est visible que dans " +
                "ce journal serveur — voir PasswordResetNotifier.", email, code);
    }
}
