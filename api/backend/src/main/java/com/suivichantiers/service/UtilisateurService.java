package com.suivichantiers.service;

import com.suivichantiers.dto.ChantierResumeDto;
import com.suivichantiers.dto.TacheResumeDto;
import com.suivichantiers.dto.UtilisateurDetailDto;
import com.suivichantiers.dto.UtilisateurDto;
import com.suivichantiers.dto.UtilisateurRequest;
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
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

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

    public UtilisateurService(UtilisateurRepository utilisateurRepository,
                               RoleRepository roleRepository,
                               EntrepriseRepository entrepriseRepository,
                               TacheRepository tacheRepository,
                               EntrepriseGuard entrepriseGuard) {
        this.utilisateurRepository = utilisateurRepository;
        this.roleRepository = roleRepository;
        this.entrepriseRepository = entrepriseRepository;
        this.tacheRepository = tacheRepository;
        this.entrepriseGuard = entrepriseGuard;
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
