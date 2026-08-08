package com.suivichantiers.service;

/**
 * Canal d'envoi du code de réinitialisation de mot de passe à
 * l'utilisateur. Interface volontairement minimale pour rester
 * indépendante du canal réel (e-mail, SMS...).
 *
 * Ce projet ne configure aucun fournisseur d'e-mail/SMS (pas de serveur
 * SMTP, pas de clé API) : {@link LoggingPasswordResetNotifier} se contente
 * de journaliser le code, ce qui est suffisant pour le développement et la
 * démonstration. En production, remplacer cette implémentation par un
 * envoi réel (ex. spring-boot-starter-mail + JavaMailSender, ou un
 * fournisseur transactionnel comme SendGrid/Twilio) sans changer
 * AuthService, qui ne dépend que de cette interface.
 */
public interface PasswordResetNotifier {
    void envoyerCode(String email, String code);
}
