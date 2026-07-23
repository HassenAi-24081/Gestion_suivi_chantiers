package com.suivichantiers.model;

import com.suivichantiers.model.enums.TachePriorite;
import com.suivichantiers.model.enums.TacheStatut;
import jakarta.persistence.*;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDate;
import java.util.HashSet;
import java.util.Set;

/**
 * Entité Tâche — champs alignés sur le modèle de données (§9.1) :
 * id, chantier_id, titre, description, date_debut, date_fin,
 * avancement (%), statut, priorité, responsable_id.
 *
 * L'avancement théorique n'est pas stocké : calculé au prorata du temps
 * écoulé par ChantierService (règle §12.1), identique à
 * frontend/lib/logic/regles_metier.dart#avancementTheoriqueTache.
 */
@Entity
@Table(name = "taches")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Tache {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "chantier_id", nullable = false)
    private Chantier chantier;

    @NotBlank
    @Column(nullable = false)
    private String titre;

    @Column(length = 2000)
    private String description;

    @Column(name = "date_debut", nullable = false)
    private LocalDate dateDebut;

    @Column(name = "date_fin", nullable = false)
    private LocalDate dateFin;

    /** Saisi manuellement par le chef de chantier — 0 à 100. */
    @DecimalMin("0.0")
    @DecimalMax("100.0")
    @Column(nullable = false)
    private Double avancement = 0.0;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private TacheStatut statut = TacheStatut.A_FAIRE;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private TachePriorite priorite = TachePriorite.NORMALE;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "responsable_id")
    private Utilisateur responsable;

    /** Dépendances / jalons — auto-relation N,N portée par tache_dependance. */
    @ManyToMany
    @JoinTable(
            name = "tache_dependance",
            joinColumns = @JoinColumn(name = "tache_id"),
            inverseJoinColumns = @JoinColumn(name = "depend_de_id")
    )
    private Set<Tache> dependances = new HashSet<>();
}
