package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

/**
 * Envoi réel (SMTP, via {@link JavaMailSender}) du code de réinitialisation
 * de mot de passe. Actif dès que {@code mail.enabled=true} et que
 * {@code spring.mail.*} (host/port/username/password — voir
 * application.yml) pointe vers un compte SMTP valide ; sinon
 * {@link LoggingPasswordResetNotifier} reste actif à sa place.
 */
@Service
@ConditionalOnProperty(name = "mail.enabled", havingValue = "true")
public class JavaMailPasswordResetNotifier implements PasswordResetNotifier {

    private static final Logger log = LoggerFactory.getLogger(JavaMailPasswordResetNotifier.class);

    private final JavaMailSender mailSender;
    private final String from;

    public JavaMailPasswordResetNotifier(JavaMailSender mailSender, @Value("${mail.from}") String from) {
        this.mailSender = mailSender;
        this.from = from;
    }

    @Override
    public void envoyerCode(String email, String code) {
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(from);
        message.setTo(email);
        message.setSubject("BuildTrack — Code de réinitialisation de mot de passe");
        message.setText(
                "Voici votre code de réinitialisation : " + code + "\n\n" +
                        "Ce code est valable 15 minutes. Si vous n'êtes pas à l'origine de cette " +
                        "demande, vous pouvez ignorer cet e-mail.");
        try {
            mailSender.send(message);
        } catch (Exception e) {
            // On ne relance pas l'exception : AuthService#demanderReinitialisation
            // répond toujours 200 pour ne pas exposer quels comptes existent, et
            // un incident SMTP ne doit pas faire échouer la requête côté client.
            log.error("Échec de l'envoi du code de réinitialisation à {}", email, e);
        }
    }
}
