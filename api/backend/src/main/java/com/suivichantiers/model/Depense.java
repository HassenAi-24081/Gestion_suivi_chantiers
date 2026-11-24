package com.suivichantiers.model;

import com.suivichantiers.model.enums.StatutDepense;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Entité Dépense — champs alignés sur le modèle de données (§9.1) :
 * id, chantier_id, utilisateur_id, catégorie, montant, date, justificatif.
 *
 * Règle §12.3 : seules les dépenses au statut VALIDEE entrent dans le
 * calcul du budget consommé (voir ChantierService).
 */
@Entity
@Table(name = "depenses")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Depense {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "chantier_id", nullable = false)
    private Chantier chantier;

    /** Auteur de la déclaration de dépense. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "utilisateur_id", nullable = false)
    private Utilisateur utilisateur;

    @NotBlank
    @Column(nullable = false)
    private String categorie;

    @Column(nullable = false, precision = 14, scale = 2)
    private BigDecimal montant;

    @Column(nullable = false)
    private LocalDate date;

    /** Photo de facture / bon de commande — obligatoire pour être prise en compte (§12.3). */
    private String justificatif;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private StatutDepense statut = StatutDepense.EN_ATTENTE;
}
