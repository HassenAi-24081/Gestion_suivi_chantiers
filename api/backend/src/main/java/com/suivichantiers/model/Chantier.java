package com.suivichantiers.model;

import com.suivichantiers.model.enums.ChantierStatut;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.HashSet;
import java.util.Set;

/**
 * Entité Chantier — champs alignés sur le modèle de données (§9.1) :
 * id, nom, description, adresse, date_debut, date_fin, budget, statut.
 *
 * L'avancement réel/théorique et le budget réalisé ne sont PAS des colonnes
 * de cette table : ce sont des agrégats calculés par ChantierService à
 * partir des Tâches et Dépenses rattachées (mêmes règles que
 * frontend/lib/logic/regles_metier.dart, §12.1-12.3), afin d'éviter toute
 * donnée dupliquée/désynchronisée.
 */
@Entity
@Table(name = "chantiers")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Chantier {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /**
     * Entreprise propriétaire du chantier — clé de voûte du cloisonnement
     * multi-entreprise (isolation stricte des données, voir
     * security.EntrepriseGuard). Tâches, rapports, photos, dépenses et
     * alertes n'ont pas de lien direct vers Entreprise : leur portée est
     * toujours dérivée de ce champ via leur chantier de rattachement.
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "entreprise_id", nullable = false)
    private Entreprise entreprise;

    @NotBlank
    @Column(nullable = false)
    private String nom;

    @Column(length = 2000)
    private String description;

    @NotBlank
    @Column(nullable = false)
    private String adresse;

    private Double latitude;
    private Double longitude;

    @Column(name = "date_debut", nullable = false)
    private LocalDate dateDebut;

    @Column(name = "date_fin", nullable = false)
    private LocalDate dateFin;

    @Column(nullable = false, precision = 14, scale = 2)
    private BigDecimal budget;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private ChantierStatut statut = ChantierStatut.PLANIFIE;

    /**
     * Conducteur de travaux responsable du chantier — obligatoire à la
     * création (voir ChantierRequest#conducteurId / ChantierService).
     * Distinct de {@link #equipe} : un chantier a exactement UN conducteur
     * de travaux, qui porte la responsabilité de suivi, alors que
     * l'équipe peut compter plusieurs membres de rôles variés. C'est ce
     * champ qui détermine les chantiers visibles par un utilisateur de
     * rôle CONDUCTEUR (voir ChantierService#listerTous /
     * EntrepriseGuard#verifierAccesConducteur) : il ne doit voir que les
     * chantiers qui lui sont attribués.
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "conducteur_id", nullable = false)
    private Utilisateur conducteur;

    /** Seuil de dépassement budgétaire, fraction du budget (0.80 = 80%) — §12.3. */
    @Column(name = "seuil_alerte_budget", nullable = false)
    private Double seuilAlerteBudget = 0.80;

    /** Tolérance de retard en points de pourcentage — §12.2. */
    @Column(name = "tolerance_retard", nullable = false)
    private Double toleranceRetard = 5.0;

    /** Relation N,N Utilisateur-Chantier, portée par la table chantier_affectation (§9.2). */
    @ManyToMany
    @JoinTable(
            name = "chantier_affectation",
            joinColumns = @JoinColumn(name = "chantier_id"),
            inverseJoinColumns = @JoinColumn(name = "utilisateur_id")
    )
    private Set<Utilisateur> equipe = new HashSet<>();
}
