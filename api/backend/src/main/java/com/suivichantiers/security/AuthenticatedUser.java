package com.suivichantiers.security;

import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.Permission;
import com.suivichantiers.model.enums.RoleType;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.User;

import java.util.HashSet;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Principal Spring Security de l'utilisateur authentifié pour la requête
 * courante. Porte à la fois le rôle (autorité "ROLE_xxx", pour
 * hasRole(...)) et l'ensemble de ses permissions (autorités "xxx", pour
 * hasAuthority(...)) — voir Role#permissions / RolePermissionInitializer.
 *
 * Reconstitué à chaque requête par {@link JwtAuthenticationFilter} à partir
 * de l'utilisateur en base (et non uniquement du contenu du jeton), afin
 * qu'une modification de rôle/permissions ou une désactivation de compte
 * soit prise en compte immédiatement sans attendre l'expiration du jeton.
 */
public class AuthenticatedUser extends User {

    private final Long id;
    private final RoleType role;
    private final Long entrepriseId;
    private final Set<Permission> permissions;

    public AuthenticatedUser(Utilisateur u) {
        super(u.getEmail(), u.getMotDePasse(), buildAuthorities(u));
        this.id = u.getId();
        this.role = u.getRole().getNom();
        this.entrepriseId = u.getEntreprise() != null ? u.getEntreprise().getId() : null;
        this.permissions = new HashSet<>(u.getRole().getPermissions());
    }

    private static Set<GrantedAuthority> buildAuthorities(Utilisateur u) {
        Set<GrantedAuthority> authorities = u.getRole().getPermissions().stream()
                .map(p -> (GrantedAuthority) new SimpleGrantedAuthority(p.name()))
                .collect(Collectors.toSet());
        authorities.add(new SimpleGrantedAuthority("ROLE_" + u.getRole().getNom().name()));
        return authorities;
    }

    public Long getId() {
        return id;
    }

    public RoleType getRole() {
        return role;
    }

    public Long getEntrepriseId() {
        return entrepriseId;
    }

    public Set<Permission> getPermissions() {
        return permissions;
    }

    public boolean has(Permission permission) {
        return permissions.contains(permission);
    }

    public boolean estAuteur(Long autreUtilisateurId) {
        return id.equals(autreUtilisateurId);
    }
}
