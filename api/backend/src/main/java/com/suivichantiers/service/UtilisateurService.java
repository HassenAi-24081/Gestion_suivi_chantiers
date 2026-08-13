package com.suivichantiers.service;

import com.suivichantiers.dto.ChantierResumeDto;
import com.suivichantiers.dto.TacheResumeDto;
import com.suivichantiers.dto.UtilisateurDetailDto;
import com.suivichantiers.dto.UtilisateurDto;
import com.suivichantiers.dto.UtilisateurRequest;
import com.suivichantiers.exception.AuthException;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Role;
import com.suivichantiers.model.Tache;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.Permission;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.RoleRepository;
import com.suivichantiers.repository.TacheRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.security.EntrepriseGuard;
import com.suivichantiers.util.EnumMapper;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.util.List;

/**
 * Gestion des utilisateurs. Isolation multi-entreprise stricte (voir
 * security.EntrepriseGuard) :
 * <ul>
 *   <li>La liste complète des utilisateurs n'est accessible qu'à l'Admin
 *   Entreprise (ses propres utilisateurs uniquement) ou au Super Admin
 *   (utilisateurs de la plateforme entière).</li>
 *   <li>Chaque utilisateur peut toujours consulter sa propre fiche.</li>
 *   <li>Un Admin Entreprise ne peut consulter/modifier/supprimer que les
 *   utilisateurs de sa propre entreprise.</li>
 * </ul>
 */
@Service
@Transactional(readOnly = true)
public class UtilisateurService {

    private final UtilisateurRepository utilisateurRepository;
    private final RoleRepository roleRepository;
    private final EntrepriseRepository entrepriseRepository;
    private final TacheRepository tacheRepository;
    private final EntrepriseGuard entrepriseGuard;
    private final PasswordEncoder passwordEncoder;
    private final EmailService emailService;

    /** Longueur du mot de passe temporaire généré à la création d'un compte (même politique que DemandeEntrepriseService). */
    private static final int LONGUEUR_MOT_DE_PASSE = 14;
    private static final String CARACTERES_MOT_DE_PASSE =
            "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%&*";
    private static final SecureRandom RANDOM = new SecureRandom();

    public UtilisateurService(UtilisateurRepository utilisateurRepository,
                               RoleRepository roleRepository,
                               EntrepriseRepository entrepriseRepository,
                               TacheRepository tacheRepository,
                               EntrepriseGuard entrepriseGuard,
                               PasswordEncoder passwordEncoder,
                               EmailService emailService) {
        this.utilisateurRepository = utilisateurRepository;
        this.roleRepository = roleRepository;
        this.entrepriseRepository = entrepriseRepository;
        this.tacheRepository = tacheRepository;
        this.entrepriseGuard = entrepriseGuard;
        this.passwordEncoder = passwordEncoder;
        this.emailService = emailService;
    }

    /**
     * Page "Utilisateurs" (Admin Entreprise) : uniquement les utilisateurs
     * de sa propre entreprise. Le Super Admin (UTILISATEURS_GERER_GLOBAL)
     * voit la liste complète de la plateforme.
     */
    public List<UtilisateurDto> listerTous(AuthenticatedUser demandeur) {
        List<Utilisateur> utilisateurs = entrepriseGuard.estSuperAdmin(demandeur)
                ? utilisateurRepository.findAll()
                : utilisateurRepository.findByEntreprise_Id(demandeur.getEntrepriseId());
        return utilisateurs.stream().map(DtoMapper::toDto).toList();
    }

    /**
     * Fiche détail d'un utilisateur — accessible :
     * - à l'utilisateur lui-même (sa propre fiche, "User Profile") ;
     * - à un Admin Entreprise de la même entreprise (page Utilisateurs) ;
     * - au Super Admin.
     * Inclut les tâches et chantiers assignés (voir cahier des charges).
     */
    public UtilisateurDetailDto obtenirDetail(Long id, AuthenticatedUser demandeur) {
        Utilisateur u = trouverEntite(id);
        verifierAccesLecture(u, demandeur);

        List<Tache> taches = tacheRepository.findByResponsable_Id(u.getId());
        List<TacheResumeDto> tachesDto = taches.stream()
                .map(t -> new TacheResumeDto(
                        t.getId().toString(),
                        t.getTitre(),
                        EnumMapper.tacheStatutToDart(t.getStatut()),
                        t.getChantier().getId().toString(),
                        t.getChantier().getNom()))
                .toList();

        List<ChantierResumeDto> chantiersDto = u.getChantiersAffectes() == null
                ? List.of()
                : u.getChantiersAffectes().stream()
                        .map(c -> new ChantierResumeDto(
                                c.getId().toString(),
                                c.getNom(),
                                EnumMapper.chantierStatutToDart(c.getStatut())))
                        .toList();

        return new UtilisateurDetailDto(DtoMapper.toDto(u), tachesDto, chantiersDto);
    }

    /** Conservé pour un usage interne simple (sans détail enrichi). */
    public UtilisateurDto obtenirParId(Long id, AuthenticatedUser demandeur) {
        Utilisateur u = trouverEntite(id);
        verifierAccesLecture(u, demandeur);
        return DtoMapper.toDto(u);
    }

    Utilisateur trouverEntite(Long id) {
        return utilisateurRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Utilisateur", id));
    }

    /**
     * Un utilisateur peut toujours consulter sa propre fiche ; sinon il
     * faut être Super Admin, ou Admin Entreprise (ENTREPRISE_UTILISATEURS_GERER)
     * de la même entreprise que la cible.
     */
    private void verifierAccesLecture(Utilisateur cible, AuthenticatedUser demandeur) {
        if (entrepriseGuard.estSoiMeme(cible.getId(), demandeur)) {
            return;
        }
        if (entrepriseGuard.estSuperAdmin(demandeur)) {
            return;
        }
        if (demandeur == null || !demandeur.has(Permission.ENTREPRISE_UTILISATEURS_GERER)) {
            throw new AccessDeniedException(
                    "Seul l'Admin Entreprise peut consulter la fiche d'un autre utilisateur.");
        }
        entrepriseGuard.verifierUtilisateurCible(cible, demandeur);
    }

    /**
     * Création d'un utilisateur par un Admin Entreprise (ou un Super
     * Admin) depuis l'écran "Ajouter un utilisateur" — DISTINCT de
     * {@link com.suivichantiers.service.AuthService#inscrire}, la route
     * d'auto-inscription publique :
     * <ul>
     *   <li>Route authentifiée, protégée par
     *   ENTREPRISE_UTILISATEURS_GERER/UTILISATEURS_GERER_GLOBAL (voir
     *   UtilisateurController#creer) — jamais accessible anonymement.</li>
     *   <li>Ne renvoie aucun jeton JWT et ne touche donc jamais à la
     *   session de l'appelant : contrairement à AuthService#inscrire (qui
     *   émet un token pour le compte fraîchement créé, utile pour l'auto-
     *   inscription), cette méthode retourne simplement le profil créé.
     *   C'est ce qui corrige le bug où créer un utilisateur déconnectait
     *   l'Admin Entreprise de son propre compte pour le remplacer par
     *   celui du nouvel utilisateur.</li>
     *   <li>Le mot de passe n'est PAS fourni par l'appelant : il est
     *   généré aléatoirement côté serveur (voir genererMotDePasseTemporaire),
     *   haché avec bcrypt avant d'être persisté, et n'existe en clair que
     *   le temps de cet appel pour être transmis par e-mail — jamais
     *   loggé, jamais renvoyé dans la réponse HTTP.</li>
     *   <li>Isolation multi-entreprise : un Admin Entreprise ne peut créer
     *   des utilisateurs que dans SA PROPRE entreprise (EntrepriseGuard
     *   rejette toute tentative de cibler une autre entreprise, y compris
     *   en falsifiant entrepriseId) ; seul le Super Admin peut cibler une
     *   entreprise arbitraire.</li>
     * </ul>
     */
    @Transactional
    public UtilisateurDto creer(UtilisateurRequest request, AuthenticatedUser demandeur) {
        RoleType role = EnumMapper.roleFromDart(request.role());

        if (role == RoleType.SUPER_ADMIN) {
            throw new AuthException(
                    "Le rôle Super Admin ne peut pas être créé depuis cet écran ; " +
                            "utilisez l'interface d'administration web dédiée.");
        }
        if (role == RoleType.ADMIN_ENTREPRISE) {
            // Même règle que AuthService#inscrire : ce rôle n'est attribué
            // qu'automatiquement à la validation d'une demande de création
            // d'entreprise, jamais depuis cet écran de gestion d'équipe.
            throw new AuthException(
                    "Le rôle Admin Entreprise est attribué automatiquement lors de la validation " +
                            "d'une demande de création d'entreprise, pas depuis cet écran.");
        }
        if (utilisateurRepository.existsByEmail(request.email())) {
            throw new BadRequestException("Un compte existe déjà avec cet email");
        }

        // L'entreprise ciblée : celle de l'appelant par défaut (ou
        // explicitement fournie, mais alors vérifiée contre l'entreprise
        // de l'appelant — sauf Super Admin, qui peut cibler n'importe
        // laquelle). Ne JAMAIS faire confiance à entrepriseId sans cette
        // vérification : voir EntrepriseGuard#verifierEntreprise.
        Long entrepriseId;
        if (request.entrepriseId() != null && !request.entrepriseId().isBlank()) {
            entrepriseId = Long.valueOf(request.entrepriseId());
        } else if (!entrepriseGuard.estSuperAdmin(demandeur)) {
            entrepriseId = demandeur.getEntrepriseId();
        } else {
            throw new BadRequestException("entrepriseId est obligatoire");
        }
        entrepriseGuard.verifierEntreprise(entrepriseId, demandeur);
        Entreprise entreprise = entrepriseRepository.findById(entrepriseId)
                .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", entrepriseId));

        String motDePasseTemporaire = genererMotDePasseTemporaire();

        Utilisateur u = new Utilisateur();
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        u.setMotDePasse(passwordEncoder.encode(motDePasseTemporaire));
        Role roleEntite = trouverOuCreerRole(role);
        u.setRole(roleEntite);
        u.setEntreprise(entreprise);
        u.setActif(true);

        Utilisateur enregistre = utilisateurRepository.save(u);

        // L'e-mail n'est envoyé qu'une fois la création effectivement
        // persistée avec succès (save() ci-dessus a réussi et n'a levé
        // aucune exception) — jamais avant. Les permissions listées sont
        // lues directement sur le rôle enregistré, pour garantir qu'elles
        // correspondent exactement à ce que ce compte peut faire.
        emailService.envoyerCreationCompteUtilisateur(
                enregistre.getEmail(),
                enregistre.getNom(),
                enregistre.getPrenom(),
                EnumMapper.roleLabelFr(role),
                roleEntite.getPermissions().stream().map(EnumMapper::permissionLabelFr).sorted().toList(),
                entreprise.getNom(),
                motDePasseTemporaire
        );

        return DtoMapper.toDto(enregistre);
    }

    private String genererMotDePasseTemporaire() {
        StringBuilder sb = new StringBuilder(LONGUEUR_MOT_DE_PASSE);
        for (int i = 0; i < LONGUEUR_MOT_DE_PASSE; i++) {
            sb.append(CARACTERES_MOT_DE_PASSE.charAt(RANDOM.nextInt(CARACTERES_MOT_DE_PASSE.length())));
        }
        return sb.toString();
    }

    @Transactional
    public UtilisateurDto mettreAJour(Long id, UtilisateurRequest request, AuthenticatedUser demandeur) {
        Utilisateur u = trouverEntite(id);
        // Un Admin Entreprise ne peut modifier que les utilisateurs de sa
        // propre entreprise ; le Super Admin peut agir sur n'importe quel
        // compte (hors promotion Super Admin, bloquée plus bas).
        entrepriseGuard.verifierUtilisateurCible(u, demandeur);

        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        if (request.role() != null) {
            RoleType nouveauRole = EnumMapper.roleFromDart(request.role());
            if (nouveauRole == RoleType.SUPER_ADMIN) {
                // La promotion/rétrogradation Super Admin passe uniquement par
                // l'interface d'administration web (AdminAuthController), pas
                // par cette route générique de gestion des utilisateurs.
                throw new BadRequestException(
                        "Le rôle Super Admin ne peut pas être attribué via cette route ; " +
                        "utilisez l'interface d'administration web dédiée.");
            }
            u.setRole(trouverOuCreerRole(nouveauRole));
        }
        if (request.entrepriseId() != null) {
            // Seul le Super Admin peut faire changer un utilisateur
            // d'entreprise ; un Admin Entreprise ne peut pas "exporter" un
            // de ses employés vers une autre entreprise (ni en importer un
            // en falsifiant ce champ).
            if (!entrepriseGuard.estSuperAdmin(demandeur)) {
                throw new AccessDeniedException(
                        "Seul un Super Admin peut modifier le rattachement d'un utilisateur à une entreprise.");
            }
            if (request.entrepriseId().isBlank()) {
                u.setEntreprise(null);
            } else {
                Entreprise entreprise = entrepriseRepository.findById(Long.valueOf(request.entrepriseId()))
                        .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", request.entrepriseId()));
                u.setEntreprise(entreprise);
            }
        }
        if (request.actif() != null) {
            u.setActif(request.actif());
        }
        return DtoMapper.toDto(utilisateurRepository.save(u));
    }

    @Transactional
    public void supprimer(Long id, AuthenticatedUser demandeur) {
        Utilisateur u = trouverEntite(id);
        entrepriseGuard.verifierUtilisateurCible(u, demandeur);
        utilisateurRepository.delete(u);
    }

    /**
     * "Modifier mes informations" — écran Profil (self-service). Un
     * utilisateur ne peut modifier que sa propre fiche (nom, prénom, email,
     * téléphone), jamais son rôle, son entreprise de rattachement ni son
     * statut actif : ces champs ne figurent même pas dans
     * {@link com.suivichantiers.dto.ModifierProfilRequest}, donc aucune
     * élévation de privilège n'est possible via cette route.
     */
    @Transactional
    public UtilisateurDto modifierMonProfil(AuthenticatedUser demandeur, com.suivichantiers.dto.ModifierProfilRequest request) {
        if (demandeur == null) {
            throw new AccessDeniedException("Authentification requise.");
        }
        Utilisateur u = trouverEntite(demandeur.getId());

        if (!u.getEmail().equalsIgnoreCase(request.email())
                && utilisateurRepository.existsByEmail(request.email())) {
            throw new BadRequestException("Un compte existe déjà avec cet email");
        }

        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        return DtoMapper.toDto(utilisateurRepository.save(u));
    }

    @Transactional
    Role trouverOuCreerRole(RoleType type) {
        return roleRepository.findByNom(type)
                .orElseGet(() -> {
                    Role r = new Role();
                    r.setNom(type);
                    return roleRepository.save(r);
                });
    }
}
