package com.suivichantiers.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.Set;

/**
 * Entité Utilisateur — champs alignés sur le modèle de données (§9.1) :
 * id, nom, prénom, email, téléphone, mot_de_passe, rôle, actif, date_creation.
 * Miroir de frontend/lib/models/utilisateur.dart.
 */
@Entity
@Table(name = "utilisateurs")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Utilisateur {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @NotBlank
    @Column(nullable = false)
    private String nom;

    private String prenom;

    @Email
    @NotBlank
    @Column(nullable = false, unique = true)
    private String email;

    private String telephone;

    /** Haché (bcrypt) — jamais stocké ni sérialisé en clair (§13.3). */
    @NotBlank
    @Column(name = "mot_de_passe", nullable = false)
    @JsonIgnore
    private String motDePasse;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "role_id", nullable = false)
    private Role role;

    /**
     * Entreprise de rattachement. Obligatoire pour tous les rôles sauf
     * SUPER_ADMIN, qui gère la plateforme au global et n'appartient à
     * aucune entreprise (voir AuthService pour la validation).
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "entreprise_id")
    private Entreprise entreprise;

    @Column(nullable = false)
    private boolean actif = true;

    @Column(name = "date_creation", nullable = false, updatable = false)
    private LocalDateTime dateCreation = LocalDateTime.now();

    /**
     * Réinitialisation de mot de passe (§16 — écran « Mot de passe oublié »).
     * `resetCodeHash` est le hachage bcrypt du code à 6 chiffres envoyé à
     * l'utilisateur (jamais stocké en clair, jamais sérialisé), valide
     * jusqu'à `resetCodeExpiration`. Effacés dès qu'ils sont utilisés ou
     * qu'un nouveau code est demandé.
     */
    @JsonIgnore
    @Column(name = "reset_code_hash")
    private String resetCodeHash;

    @JsonIgnore
    @Column(name = "reset_code_expiration")
    private LocalDateTime resetCodeExpiration;

    /** Relation N,N portée par la table d'affectation chantier_affectation (§9.2). */
    @ManyToMany(mappedBy = "equipe")
    @JsonIgnore
    private Set<Chantier> chantiersAffectes = new HashSet<>();
}
