package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

/**
 * Implémentation par défaut d'{@link EmailService} : journalise chaque
 * e-mail au lieu de l'envoyer. Active tant que {@code mail.enabled} n'est
 * pas à {@code true} (voir application.yml) — dès qu'un SMTP réel est
 * configuré, {@link SmtpEmailService} prend le relais automatiquement,
 * sans rien changer aux services appelants.
 */
@Service
@ConditionalOnProperty(name = "mail.enabled", havingValue = "false", matchIfMissing = true)
public class LoggingEmailService implements EmailService {

    private static final Logger log = LoggerFactory.getLogger(LoggingEmailService.class);

    private static final String AUCUN_ENVOI =
            "Aucun service d'e-mail n'est configuré (mail.enabled=false) : ce message n'est visible que dans ce journal serveur.";

    @Override
    public void envoyerCodeReinitialisation(String email, String code, int dureeValiditeMinutes) {
        log.info("[Réinitialisation mot de passe] Code pour {} : {} (valide {} minutes). {}",
                email, code, dureeValiditeMinutes, AUCUN_ENVOI);
    }

    @Override
    public void envoyerIdentifiantsApprobation(String email, String motDePasseTemporaire, String nomEntreprise) {
        log.info("[Entreprise approuvée] Identifiants temporaires pour {} (entreprise « {} ») : mot de passe = {}. {}",
                email, nomEntreprise, motDePasseTemporaire, AUCUN_ENVOI);
    }

    @Override
    public void envoyerNotificationRejet(String email, String nomEntreprise, String motifRejet) {
        log.info("[Entreprise rejetée] Notification pour {} (entreprise « {} »), motif : {}. {}",
                email, nomEntreprise, motifRejet == null || motifRejet.isBlank() ? "(non précisé)" : motifRejet,
                AUCUN_ENVOI);
    }

    @Override
    public void envoyerConfirmationSoumission(String email, String nomEntreprise) {
        log.info("[Demande soumise] Accusé de réception pour {} (entreprise « {} »). {}",
                email, nomEntreprise, AUCUN_ENVOI);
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
        log.info(
                "[Tâche assignée] {} — « {} » sur le chantier « {} » ({} → {}, priorité {}, statut {}) pour {}. {}",
                prenomDestinataire, titreTache, nomChantier, dateDebutFormatee, dateFinFormatee,
                prioriteLabel, statutLabel, email, AUCUN_ENVOI);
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
        log.info(
                "[Compte créé] {} {} <{}> — entreprise « {} », rôle {}, permissions {}, mot de passe temporaire = {}. {}",
                prenom, nom, email, nomEntreprise, roleLabel, permissionsLabels, motDePasseTemporaire, AUCUN_ENVOI);
    }
}
