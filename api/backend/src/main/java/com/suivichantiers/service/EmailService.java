package com.suivichantiers.service;

/**
 * Point d'entrée unique pour tous les e-mails envoyés par l'application.
 * Interface volontairement indépendante du canal réel (SMTP, fournisseur
 * transactionnel...) afin que les services métier (AuthService,
 * DemandeEntrepriseService) ne dépendent que du contrat ci-dessous.
 *
 * Deux implémentations coexistent, sélectionnées par la propriété
 * {@code mail.enabled} (voir application.yml) :
 * <ul>
 *   <li>{@link LoggingEmailService} — journalise au lieu d'envoyer ;
 *       active par défaut, pratique en développement sans compte SMTP.</li>
 *   <li>{@link SmtpEmailService} — envoi réel via {@link
 *       org.springframework.mail.javamail.JavaMailSender} ; active dès que
 *       {@code mail.enabled=true} et qu'un SMTP valide est configuré.</li>
 * </ul>
 */
public interface EmailService {

    /**
     * Code de réinitialisation de mot de passe (écran "Mot de passe
     * oublié"). Le code est déjà généré et haché en base par AuthService
     * avant cet appel — cette méthode ne fait qu'informer l'utilisateur du
     * code en clair et de sa durée de validité.
     */
    void envoyerCodeReinitialisation(String email, String code, int dureeValiditeMinutes);

    /**
     * Approbation d'une demande d'entreprise : l'Entreprise et le compte
     * ADMIN_ENTREPRISE existent déjà en base à cet appel (voir
     * DemandeEntrepriseService#approuver) — cette méthode transmet au
     * responsable le mot de passe temporaire en clair, qui n'est lui-même
     * jamais persisté.
     */
    void envoyerIdentifiantsApprobation(String email, String motDePasseTemporaire, String nomEntreprise);

    /**
     * Rejet d'une demande d'entreprise. {@code motifRejet} peut être
     * {@code null} ou vide si aucun motif n'a été renseigné, auquel cas le
     * message reste générique.
     */
    void envoyerNotificationRejet(String email, String nomEntreprise, String motifRejet);

    /**
     * Accusé de réception immédiat après le dépôt d'une demande
     * d'inscription d'entreprise, avant tout traitement par un Super
     * Admin.
     */
    void envoyerConfirmationSoumission(String email, String nomEntreprise);

    /**
     * Affectation d'une tâche à un utilisateur (création d'une tâche avec
     * un responsable, ou changement de responsable sur une tâche
     * existante) — voir TacheService#notifierResponsableSiAssigne. Les
     * dates et labels de statut/priorité sont déjà formatés en français
     * par l'appelant : cette interface reste volontairement indépendante
     * des types d'entité/énumération du domaine.
     */
    void envoyerNotificationAffectationTache(
            String email,
            String prenomDestinataire,
            String titreTache,
            String descriptionTache,
            String nomChantier,
            String dateDebutFormatee,
            String dateFinFormatee,
            String prioriteLabel,
            String statutLabel
    );

    /**
     * Création d'un compte par un Admin Entreprise (ou un Super Admin)
     * depuis l'écran "Ajouter un utilisateur" — voir
     * UtilisateurService#creer, où le compte existe déjà en base (avec
     * son mot de passe temporaire haché) avant cet appel. {@code
     * permissionsLabels} reflète exactement les permissions du rôle
     * attribué (lues sur l'entité Role au moment de l'appel, jamais
     * recopiées/hardcodées), pour qu'il n'y ait aucun écart possible
     * entre ce que l'e-mail annonce et ce que le compte peut réellement
     * faire.
     */
    void envoyerCreationCompteUtilisateur(
            String email,
            String nom,
            String prenom,
            String roleLabel,
            java.util.List<String> permissionsLabels,
            String nomEntreprise,
            String motDePasseTemporaire
    );
}
