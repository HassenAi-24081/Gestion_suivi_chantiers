package com.suivichantiers.service;

import com.suivichantiers.dto.DemandeEntrepriseDto;
import com.suivichantiers.dto.DemandeEntrepriseRequest;
import com.suivichantiers.dto.EntrepriseDto;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.DemandeEntreprise;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.model.enums.StatutValidationEntreprise;
import com.suivichantiers.repository.DemandeEntrepriseRepository;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Demande de création d'entreprise (dossier temporaire déposé
 * publiquement) et son approbation/rejet par un Super Admin — voir
 * AdminEntrepriseController pour le pendant "entreprise déjà existante".
 *
 * L'approbation ({@link #approuver}) est le cœur du flux : Entreprise,
 * puis Utilisateur ADMIN_ENTREPRISE, mot de passe temporaire généré et
 * haché, envoi des identifiants, puis suppression de la demande. Notez que
 * {@link EmailService} intercepte volontairement ses propres erreurs
 * d'envoi (voir SmtpEmailService) : un incident SMTP est journalisé mais
 * ne fait pas échouer/annuler l'approbation, qui reste effective même si
 * l'e-mail n'a pas pu partir (le mot de passe temporaire reste alors
 * visible dans les logs serveur pour dépannage manuel).
 */
@Service
@Transactional(readOnly = true)
public class DemandeEntrepriseService {

    /** Longueur du mot de passe temporaire généré à l'approbation. */
    private static final int LONGUEUR_MOT_DE_PASSE = 14;
    private static final String CARACTERES_MOT_DE_PASSE =
            "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%&*";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final DemandeEntrepriseRepository demandeEntrepriseRepository;
    private final EntrepriseRepository entrepriseRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final UtilisateurService utilisateurService;
    private final PasswordEncoder passwordEncoder;
    private final EmailService emailService;

    public DemandeEntrepriseService(DemandeEntrepriseRepository demandeEntrepriseRepository,
            EntrepriseRepository entrepriseRepository,
            UtilisateurRepository utilisateurRepository,
            UtilisateurService utilisateurService,
            PasswordEncoder passwordEncoder,
            EmailService emailService) {
        this.demandeEntrepriseRepository = demandeEntrepriseRepository;
        this.entrepriseRepository = entrepriseRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.utilisateurService = utilisateurService;
        this.passwordEncoder = passwordEncoder;
        this.emailService = emailService;
    }

    public List<DemandeEntrepriseDto> lister() {
        return demandeEntrepriseRepository.findAll().stream().map(DtoMapper::toDto).toList();
    }

    public List<DemandeEntrepriseDto> listerParStatut(StatutValidationEntreprise statut) {
        return demandeEntrepriseRepository.findByStatutValidation(statut).stream().map(DtoMapper::toDto).toList();
    }

    public DemandeEntrepriseDto obtenirParId(Long id) {
        return DtoMapper.toDto(trouverEntite(id));
    }

    DemandeEntreprise trouverEntite(Long id) {
        return demandeEntrepriseRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("DemandeEntreprise", id));
    }

    /**
     * Dépôt public d'une demande de création d'entreprise. Un accusé de
     * réception est envoyé immédiatement au responsable (voir
     * {@link EmailService#envoyerConfirmationSoumission}), avant tout
     * traitement par un Super Admin.
     */
    @Transactional
    public DemandeEntrepriseDto creer(DemandeEntrepriseRequest request) {
        DemandeEntreprise d = new DemandeEntreprise();
        d.setNomEntreprise(request.nomEntreprise());
        d.setAdresse(request.adresse());
        d.setTelephone(request.telephone());
        d.setContactEmail(request.contactEmail());
        d.setResponsableNom(request.responsableNom());
        d.setResponsablePrenom(request.responsablePrenom());
        d.setResponsableNumero(request.responsableNumero());
        d.setResponsableEmail(request.responsableEmail());
        d.setDocumentJustificatifUrl(request.documentJustificatifUrl());
        d.setDocumentJustificatifNom(request.documentJustificatifNom());
        d.setStatutValidation(StatutValidationEntreprise.EN_ATTENTE);
        DemandeEntrepriseDto dto = DtoMapper.toDto(demandeEntrepriseRepository.save(d));
        emailService.envoyerConfirmationSoumission(d.getResponsableEmail(), d.getNomEntreprise());
        return dto;
    }

    /**
     * Approbation par le Super Admin : crée l'Entreprise et son compte
     * ADMIN_ENTREPRISE, envoie les identifiants temporaires, puis supprime
     * la demande. Si la création de l'Entreprise/Utilisateur échoue, tout
     * est annulé (transaction). En revanche un échec d'envoi de l'e-mail
     * n'annule rien : il est journalisé par {@link EmailService} et
     * l'approbation reste effective (voir la Javadoc de la classe).
     */
    @Transactional
    public EntrepriseDto approuver(Long id, Long superAdminId) {
        DemandeEntreprise demande = trouverEntite(id);

        if (demande.getStatutValidation() != StatutValidationEntreprise.EN_ATTENTE) {
            throw new BadRequestException("Cette demande a déjà été traitée");
        }

        Utilisateur superAdmin = utilisateurRepository.findById(superAdminId)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", superAdminId));

        if (utilisateurRepository.existsByEmail(demande.getResponsableEmail())) {
            throw new BadRequestException("Un compte existe déjà avec l'email " + demande.getResponsableEmail());
        }

        // 1) Création de l'Entreprise, avec le document justificatif conservé.
        Entreprise entreprise = new Entreprise();
        entreprise.setNom(demande.getNomEntreprise());
        entreprise.setAdresse(demande.getAdresse());
        entreprise.setTelephone(demande.getTelephone());
        entreprise.setEmail(demande.getContactEmail());
        entreprise.setDocumentJustificatifUrl(demande.getDocumentJustificatifUrl());
        entreprise.setDocumentJustificatifNom(demande.getDocumentJustificatifNom());
        entreprise.setStatutValidation(StatutValidationEntreprise.VALIDEE);
        entreprise.setValidePar(superAdmin);
        entreprise.setDateValidation(LocalDateTime.now());
        entreprise = entrepriseRepository.save(entreprise);

        // 2) Création de l'Utilisateur ADMIN_ENTREPRISE, rattaché à l'entreprise.
        String motDePasseTemporaire = genererMotDePasseTemporaire();
        Utilisateur admin = new Utilisateur();
        admin.setNom(demande.getResponsableNom());
        admin.setPrenom(demande.getResponsablePrenom());
        admin.setEmail(demande.getResponsableEmail());
        admin.setTelephone(demande.getResponsableNumero());
        admin.setMotDePasse(passwordEncoder.encode(motDePasseTemporaire));
        admin.setRole(utilisateurService.trouverOuCreerRole(RoleType.ADMIN_ENTREPRISE));
        admin.setEntreprise(entreprise);
        admin.setActif(true);
        utilisateurRepository.save(admin);

        // 3) Envoi des identifiants temporaires (mot de passe en clair
        //    uniquement pour cet envoi — jamais persisté).
        emailService.envoyerIdentifiantsApprobation(admin.getEmail(), motDePasseTemporaire, entreprise.getNom());

        // 4) La demande n'existe plus une fois traitée avec succès.
        demandeEntrepriseRepository.delete(demande);

        return DtoMapper.toDto(entreprise);
    }

    /**
     * Rejet par le Super Admin : la demande est conservée, avec son motif,
     * pour traçabilité, et une notification est envoyée au responsable
     * (voir {@link EmailService#envoyerNotificationRejet}).
     */
    @Transactional
    public DemandeEntrepriseDto rejeter(Long id, Long superAdminId, String motif) {
        if (motif == null || motif.isBlank()) {
            throw new BadRequestException("Le motif de rejet est obligatoire");
        }
        DemandeEntreprise demande = trouverEntite(id);
        if (demande.getStatutValidation() != StatutValidationEntreprise.EN_ATTENTE) {
            throw new BadRequestException("Cette demande a déjà été traitée");
        }
        Utilisateur superAdmin = utilisateurRepository.findById(superAdminId)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", superAdminId));

        demande.setStatutValidation(StatutValidationEntreprise.REJETEE);
        demande.setValidePar(superAdmin);
        demande.setDateValidation(LocalDateTime.now());
        demande.setMotifRejet(motif);
        DemandeEntrepriseDto dto = DtoMapper.toDto(demandeEntrepriseRepository.save(demande));
        emailService.envoyerNotificationRejet(demande.getResponsableEmail(), demande.getNomEntreprise(), motif);
        return dto;
    }

    private String genererMotDePasseTemporaire() {
        StringBuilder sb = new StringBuilder(LONGUEUR_MOT_DE_PASSE);
        for (int i = 0; i < LONGUEUR_MOT_DE_PASSE; i++) {
            sb.append(CARACTERES_MOT_DE_PASSE.charAt(RANDOM.nextInt(CARACTERES_MOT_DE_PASSE.length())));
        }
        return sb.toString();
    }
}
