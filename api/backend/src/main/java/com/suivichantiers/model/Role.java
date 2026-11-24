package com.suivichantiers.model;

import com.suivichantiers.model.enums.Permission;
import com.suivichantiers.model.enums.RoleType;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.HashSet;
import java.util.Set;

/**
 * Entité Rôle — {id, nom} (§9.1). Référencée par Utilisateur.
 * Modélisée comme une table à part côté serveur (plutôt qu'un simple enum
 * inline) pour rester extensible sans migration si de nouveaux rôles
 * apparaissent ; côté mobile, RoleUtilisateur reste un enum fixe.
 *
 * Porte également l'ensemble des permissions accordées à ce rôle
 * (table de jointure role_permissions), affectées par défaut au démarrage
 * par config.RolePermissionInitializer et ajustables ensuite en base sans
 * changement de code.
 */
@Entity
@Table(name = "roles")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Role {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, unique = true)
    private RoleType nom;

    @ElementCollection(fetch = FetchType.EAGER)
    @CollectionTable(name = "role_permissions", joinColumns = @JoinColumn(name = "role_id"))
    @Enumerated(EnumType.STRING)
    @Column(name = "permission", nullable = false)
    private Set<Permission> permissions = new HashSet<>();
}
