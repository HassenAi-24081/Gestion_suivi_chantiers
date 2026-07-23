package com.suivichantiers.model;

import com.suivichantiers.model.enums.RoleType;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Entité Rôle — {id, nom} (§9.1). Référencée par Utilisateur.
 * Modélisée comme une table à part côté serveur (plutôt qu'un simple enum
 * inline) pour rester extensible sans migration si de nouveaux rôles
 * apparaissent ; côté mobile, RoleUtilisateur reste un enum fixe à 4 valeurs.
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
}
