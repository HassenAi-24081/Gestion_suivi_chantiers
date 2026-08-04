package com.suivichantiers.service;

import com.suivichantiers.dto.auth.AuthResponse;
import com.suivichantiers.dto.auth.LoginRequest;
import com.suivichantiers.dto.auth.RegisterRequest;
import com.suivichantiers.exception.AuthException;
import com.suivichantiers.mapper.DtoMapper;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.repository.UtilisateurRepository;
import com.suivichantiers.security.JwtService;
import com.suivichantiers.util.EnumMapper;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Inscription et connexion (§13.3). Le mot de passe est haché avec BCrypt
 * avant tout stockage ; il n'est jamais renvoyé (voir @JsonIgnore sur
 * Utilisateur#motDePasse).
 */
@Service
public class AuthService {

    private final UtilisateurRepository utilisateurRepository;
    private final UtilisateurService utilisateurService;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;

    public AuthService(
            UtilisateurRepository utilisateurRepository,
            UtilisateurService utilisateurService,
            PasswordEncoder passwordEncoder,
            JwtService jwtService
    ) {
        this.utilisateurRepository = utilisateurRepository;
        this.utilisateurService = utilisateurService;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
    }

    @Transactional
    public AuthResponse inscrire(RegisterRequest request) {
        if (utilisateurRepository.existsByEmail(request.email())) {
            throw new AuthException("Un compte existe déjà avec cet email");
        }

        Utilisateur u = new Utilisateur();
        u.setNom(request.nom());
        u.setPrenom(request.prenom());
        u.setEmail(request.email());
        u.setTelephone(request.telephone());
        u.setMotDePasse(passwordEncoder.encode(request.motDePasse()));
        u.setRole(utilisateurService.trouverOuCreerRole(EnumMapper.roleFromDart(request.role())));
        u.setActif(true);

        Utilisateur enregistre = utilisateurRepository.save(u);
        String token = jwtService.genererToken(enregistre.getEmail(), enregistre.getId(),
                enregistre.getRole().getNom().name());

        return AuthResponse.of(token, DtoMapper.toDto(enregistre));
    }

    @Transactional(readOnly = true)
    public AuthResponse connecter(LoginRequest request) {
        Utilisateur u = utilisateurRepository.findByEmail(request.email())
                .orElseThrow(() -> new AuthException("Email ou mot de passe incorrect"));

        if (!u.isActif()) {
            throw new AuthException("Ce compte a été désactivé");
        }
        if (!passwordEncoder.matches(request.motDePasse(), u.getMotDePasse())) {
            throw new AuthException("Email ou mot de passe incorrect");
        }

        String token = jwtService.genererToken(u.getEmail(), u.getId(), u.getRole().getNom().name());
        return AuthResponse.of(token, DtoMapper.toDto(u));
    }
}
