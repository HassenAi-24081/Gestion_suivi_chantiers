package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

/**
 * Envoi réel (SMTP, via {@link JavaMailSender}) des identifiants
 * temporaires au responsable d'une entreprise approuvée. Actif dès que
 * {@code mail.enabled=true} et que {@code spring.mail.*} pointe vers un
 * compte SMTP valide (voir application.yml) ; sinon
 * {@link LoggingEntrepriseCredentialsNotifier} reste actif à sa place.
 */
@Service
@ConditionalOnProperty(name = "mail.enabled", havingValue = "true")
public class JavaMailEntrepriseCredentialsNotifier implements EntrepriseCredentialsNotifier {

    private static final Logger log = LoggerFactory.getLogger(JavaMailEntrepriseCredentialsNotifier.class);

    private final JavaMailSender mailSender;
    private final String from;

    public JavaMailEntrepriseCredentialsNotifier(JavaMailSender mailSender, @Value("${mail.from}") String from) {
        this.mailSender = mailSender;
        this.from = from;
    }

    @Override
    public void envoyerIdentifiants(String email, String motDePasseTemporaire, String nomEntreprise) {
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(from);
        message.setTo(email);
        message.setSubject("BuildTrack — Votre entreprise « " + nomEntreprise + " » a été approuvée");
        message.setText(
                "Votre demande d'inscription pour « " + nomEntreprise + "» a été approuvée.\n\n" +
                        "Identifiants de connexion :\n" +
                        "  E-mail : " + email + "\n" +
                        "  Mot de passe temporaire : " + motDePasseTemporaire + "\n\n" +
                        "Merci de vous connecter et de changer ce mot de passe dès que possible.");
        try {
            mailSender.send(message);
        } catch (Exception e) {
            // On ne relance pas l'exception : l'entreprise et le compte
            // ADMIN_ENTREPRISE sont déjà créés en base à ce stade (voir
            // DemandeEntrepriseService#approuver) ; un incident SMTP ne doit
            // pas faire échouer l'approbation. Le mot de passe temporaire
            // reste visible dans ce journal en cas d'échec d'envoi.
            log.error("Échec de l'envoi des identifiants à {} (entreprise « {} »)", email, nomEntreprise, e);
        }
    }
}
