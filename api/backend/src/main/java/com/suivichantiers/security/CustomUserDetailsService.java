package com.suivichantiers.security;

import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.repository.UtilisateurRepository;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Charge un utilisateur par email pour Spring Security. Le "username" de
 * l'app est l'email (§9.1 : email unique). Un utilisateur inactif
 * (`actif = false`) ne peut pas s'authentifier.
 */
@Service
public class CustomUserDetailsService implements UserDetailsService {

    private final UtilisateurRepository utilisateurRepository;

    public CustomUserDetailsService(UtilisateurRepository utilisateurRepository) {
        this.utilisateurRepository = utilisateurRepository;
    }

    @Override
    public UserDetails loadUserByUsername(String email) throws UsernameNotFoundException {
        Utilisateur u = utilisateurRepository.findByEmail(email)
                .orElseThrow(() -> new UsernameNotFoundException("Aucun utilisateur pour l'email : " + email));

        return User.builder()
                .username(u.getEmail())
                .password(u.getMotDePasse())
                .disabled(!u.isActif())
                .authorities(List.of(new SimpleGrantedAuthority("ROLE_" + u.getRole().getNom().name())))
                .build();
    }
}
