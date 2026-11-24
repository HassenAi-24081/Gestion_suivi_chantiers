package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

/**
 * Envoi réel (SMTP, via {@link JavaMailSender}) de tous les e-mails de
 * l'application. Actif dès que {@code mail.enabled=true} et que
 * {@code spring.mail.*} (host/port/username/password — voir
 * application.yml) pointe vers un compte SMTP valide ; sinon
 * {@link LoggingEmailService} reste actif à sa place.
 *
 * Chaque méthode intercepte ses propres erreurs d'envoi (voir {@link
 * #envoyer}) et se contente de les journaliser : un incident SMTP ne doit
 * jamais faire échouer l'action métier qui déclenche l'e-mail (demande de
 * réinitialisation, approbation/rejet d'entreprise...). En cas d'échec, le
 * contenu du message reste visible dans les logs serveur au niveau ERROR,
 * avec la pile d'exception complète pour diagnostiquer (identifiants SMTP
 * invalides, hôte injoignable, etc.).
 */
@Service
@ConditionalOnProperty(name = "mail.enabled", havingValue = "true")
public class SmtpEmailService implements EmailService {

    private static final Logger log = LoggerFactory.getLogger(SmtpEmailService.class);

    private final JavaMailSender mailSender;
    private final String from;

    public SmtpEmailService(JavaMailSender mailSender, @Value("${mail.from}") String from) {
        this.mailSender = mailSender;
        this.from = from;
    }

    @Override
    public void envoyerCodeReinitialisation(String email, String code, int dureeValiditeMinutes) {
        envoyer(email,
                "BuildTrack — Code de réinitialisation de mot de passe",
                "Voici votre code de réinitialisation : " + code + "\n\n" +
                        "Ce code est valable " + dureeValiditeMinutes + " minutes. Si vous n'êtes pas à " +
                        "l'origine de cette demande, vous pouvez ignorer cet e-mail : votre mot de passe " +
                        "actuel reste inchangé.");
    }

    @Override
    public void envoyerIdentifiantsApprobation(String email, String motDePasseTemporaire, String nomEntreprise) {
        envoyer(email,
                "BuildTrack — Votre entreprise « " + nomEntreprise + " » a été approuvée",
                "Bonne nouvelle : votre demande d'inscription pour « " + nomEntreprise + " » a été approuvée " +
                        "par un administrateur BuildTrack.\n\n" +
                        "Voici vos identifiants de connexion :\n" +
                        "  E-mail : " + email + "\n" +
                        "  Mot de passe temporaire : " + motDePasseTemporaire + "\n\n" +
                        "Merci de vous connecter dès que possible et de changer ce mot de passe temporaire " +
                        "depuis votre profil.");
    }

    @Override
    public void envoyerNotificationRejet(String email, String nomEntreprise, String motifRejet) {
        boolean motifPrecise = motifRejet != null && !motifRejet.isBlank();
        envoyer(email,
                "BuildTrack — Votre demande d'inscription n'a pas été retenue",
                "Nous vous informons que votre demande d'inscription pour « " + nomEntreprise + " » " +
                        "n'a pas été approuvée par notre équipe.\n\n" +
                        (motifPrecise
                                ? "Motif indiqué : " + motifRejet + "\n\n"
                                : "") +
                        "Vous pouvez corriger votre dossier et soumettre une nouvelle demande à tout moment. " +
                        "Pour toute question, n'hésitez pas à nous contacter.");
    }

    @Override
    public void envoyerConfirmationSoumission(String email, String nomEntreprise) {
        envoyer(email,
                "BuildTrack — Votre demande d'inscription a bien été reçue",
                "Nous avons bien reçu votre demande d'inscription pour « " + nomEntreprise + " », ainsi que " +
                        "le document justificatif joint.\n\n" +
                        "Votre dossier est maintenant en attente d'examen par un administrateur BuildTrack. " +
                        "Vous recevrez un e-mail dès qu'une décision aura été prise.");
    }

    @Override
    public void envoyerNotificationAffectationTache(
            String email,
            String prenomDestinataire,
            String titreTache,
            String descriptionTache,
            String nomChantier,
            String dateDebutFormatee,
            String dateFinFormatee,
            String prioriteLabel,
            String statutLabel
    ) {
        boolean aDescription = descriptionTache != null && !descriptionTache.isBlank();
        envoyer(email,
                "BuildTrack — Nouvelle tâche assignée : " + titreTache,
                "Bonjour " + prenomDestinataire + ",\n\n" +
                        "Une tâche vient de vous être assignée sur le chantier « " + nomChantier + " ».\n\n" +
                        "  Tâche : " + titreTache + "\n" +
                        (aDescription ? "  Description : " + descriptionTache + "\n" : "") +
                        "  Chantier : " + nomChantier + "\n" +
                        "  Période : du " + dateDebutFormatee + " au " + dateFinFormatee + "\n" +
                        "  Priorité : " + prioriteLabel + "\n" +
                        "  Statut : " + statutLabel + "\n\n" +
                        "Connectez-vous à l'application BuildTrack pour consulter tous les détails de cette tâche.");
    }

    @Override
    public void envoyerCreationCompteUtilisateur(
            String email,
            String nom,
            String prenom,
            String roleLabel,
            java.util.List<String> permissionsLabels,
            String nomEntreprise,
            String motDePasseTemporaire
    ) {
        StringBuilder permissionsListe = new StringBuilder();
        for (String p : permissionsLabels) {
            permissionsListe.append("    • ").append(p).append("\n");
        }
        if (permissionsLabels.isEmpty()) {
            permissionsListe.append("    (aucune permission particulière associée à ce rôle)\n");
        }

        envoyer(email,
                "BuildTrack — Votre compte a été créé",
                "Bonjour " + prenom + " " + nom + ",\n\n" +
                        "Votre compte BuildTrack vient d'être créé avec succès au sein de l'entreprise « " +
                        nomEntreprise + " ».\n\n" +
                        "  Rôle attribué : " + roleLabel + "\n" +
                        "  Permissions associées à ce rôle :\n" +
                        permissionsListe +
                        "\n" +
                        "Voici vos identifiants de connexion :\n" +
                        "  E-mail : " + email + "\n" +
                        "  Mot de passe temporaire : " + motDePasseTemporaire + "\n\n" +
                        "Connectez-vous dès que possible depuis l'application BuildTrack avec ces identifiants, " +
                        "puis changez ce mot de passe temporaire depuis votre profil.");
    }

    private void envoyer(String to, String subject, String body) {
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(from);
        message.setTo(to);
        message.setSubject(subject);
        message.setText(body);
        try {
            mailSender.send(message);
            log.info("E-mail envoyé à {} — sujet : {}", to, subject);
        } catch (Exception e) {
            log.error("Échec de l'envoi de l'e-mail à {} — sujet : {}", to, subject, e);
        }
    }
}
