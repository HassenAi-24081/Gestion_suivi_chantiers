package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

/**
 * Implémentation par défaut : journalise le code au lieu de l'envoyer.
 * Voir {@link PasswordResetNotifier} pour le contexte — à remplacer par un
 * envoi e-mail/SMS réel avant mise en production.
 */
@Service
public class LoggingPasswordResetNotifier implements PasswordResetNotifier {

    private static final Logger log = LoggerFactory.getLogger(LoggingPasswordResetNotifier.class);

    @Override
    public void envoyerCode(String email, String code) {
        log.info("[Réinitialisation mot de passe] Code pour {} : {} (valide 15 minutes). " +
                "Aucun service d'e-mail/SMS n'est configuré : ce code n'est visible que dans " +
                "ce journal serveur — voir PasswordResetNotifier.", email, code);
    }
}
