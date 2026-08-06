package com.suivichantiers.service;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.LoginRequest;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.exception.AuthException;
import com.suivichantiers.exception.BadRequestException;
import com.suivichantiers.exception.ResourceNotFoundException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.EntrepriseRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.util.EnumMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Inscription et connexion — sans authentification/jeton : l'API est
 * ouverte, ces endpoints servent uniquement à créer un utilisateur et à
 * retrouver son profil à partir de son email/mot de passe.
 *
 * inscrire() est le point d'entrée PUBLIC (app mobile + web classique) et
 * refuse explicitement la création d'un SUPER_ADMIN — voir
 * inscrireSuperAdmin(), réservé à AdminAuthController (interface
 * d'administration web uniquement).
 */
@Service
public class AuthService {

    private final UtilisateurRepository utilisateurRepository;
    private final UtilisateurService utilisateurService;
    private final EntrepriseRepository entrepriseRepository;

    public AuthService(UtilisateurRepository utilisateurRepository,
                        UtilisateurService utilisateurService,
                        EntrepriseRepository entrepriseRepository) {
        this.utilisateurRepository = utilisateurRepository;
        this.utilisateurService = utilisateurService;
        this.entrepriseRepository = entrepriseRepository;
    }

    @Transactional
    public AuthResponse inscrire(RegisterRequest request) {
        RoleType role = EnumMapper.roleFromDart(request.role());

        if (role == RoleType.SUPER_ADMIN) {
            throw new AuthException(
                    "Le rôle Super Admin ne peut pas être créé via cette route publique ; " +
                    "utilisez l'interface d'administration web dédiée.");
        }

        Utilisateur u = construire(request, role);
        Utilisateur enregistre = utilisateurRepository.save(u);
        return AuthResponse.of(DtoMapper.toDto(enregistre));
    }

    /**
     * Création d'un Super Admin. À n'appeler QUE depuis AdminAuthController,
     * lui-même destiné exclusivement à l'interface d'administration web —
     * jamais exposé à/consommé par l'application mobile.
     *
     * NB : tant qu'aucune couche d'authentification (JWT/Spring Security)
     * n'est branchée sur ce projet, cette route n'est protégée qu'au niveau
     * du routing/documentation. Une fois l'authentification en place, cette
     * méthode doit en plus vérifier que l'appelant est lui-même déjà
     * Super Admin avant de continuer.
     */
    @Transactional
    public AuthResponse inscrireSuperAdmin(RegisterRequest request) {
        if (utilisateurRepository.existsByEmail(request.email())) {
            throw new AuthException("Un compte existe déjà avec cet email");
        }
        Utilisateur u = new Utilisateur();
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        u.setMotDePasse(request.motDePasse());
        u.setRole(utilisateurService.trouverOuCreerRole(RoleType.SUPER_ADMIN));
        u.setEntreprise(null);
        u.setActif(true);

        Utilisateur enregistre = utilisateurRepository.save(u);
        return AuthResponse.of(DtoMapper.toDto(enregistre));
    }

    private Utilisateur construire(RegisterRequest request, RoleType role) {
        if (utilisateurRepository.existsByEmail(request.email())) {
            throw new AuthException("Un compte existe déjà avec cet email");
        }

        Utilisateur u = new Utilisateur();
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        u.setMotDePasse(request.motDePasse());
        u.setRole(utilisateurService.trouverOuCreerRole(role));

        // Tous les rôles hors SUPER_ADMIN sont rattachés à une entreprise.
        if (request.entrepriseId() == null || request.entrepriseId().isBlank()) {
            throw new BadRequestException("entrepriseId est obligatoire pour ce rôle");
        }
        Entreprise entreprise = entrepriseRepository.findById(Long.valueOf(request.entrepriseId()))
                .orElseThrow(() -> ResourceNotFoundException.of("Entreprise", request.entrepriseId()));
        u.setEntreprise(entreprise);

        u.setActif(true);
        return u;
    }

    @Transactional(readOnly = true)
    public AuthResponse connecter(LoginRequest request) {
        Utilisateur u = utilisateurRepository.findByEmail(request.email())
                .orElseThrow(() -> new AuthException("Email ou mot de passe incorrect"));

        if (!u.isActif()) {
            throw new AuthException("Ce compte a été désactivé");
        }
        if (!u.getMotDePasse().equals(request.motDePasse())) {
            throw new AuthException("Email ou mot de passe incorrect");
        }

        return AuthResponse.of(DtoMapper.toDto(u));
    }
}
