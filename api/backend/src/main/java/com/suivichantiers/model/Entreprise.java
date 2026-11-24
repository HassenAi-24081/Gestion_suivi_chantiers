package com.suivichantiers.model;

import com.suivichantiers.model.enums.StatutValidationEntreprise;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Entité Entreprise — une entreprise du BTP inscrite sur la plateforme.
 * Chaque Utilisateur (hors Super Admin) est rattaché à une Entreprise
 * (Utilisateur#entreprise).
 *
 * Le document justificatif prouve que la personne qui crée le compte
 * entreprise est habilitée à le faire ; il est stocké hors base (Firebase
 * Storage, même convention que Photo#url) et référencé ici par son URL.
 * Le Super Admin valide ou rejette ce document via l'interface
 * d'administration web (voir AdminEntrepriseController).
 */
@Entity
@Table(name = "entreprises")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Entreprise {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @NotBlank
    @Column(nullable = false)
    private String nom;

    private String adresse;

    private String telephone;

    private String email;

    @Column(name = "date_creation", nullable = false, updatable = false)
    private LocalDateTime dateCreation = LocalDateTime.now();

    // ---- Document justificatif d'autorisation ----

    /** URL du document stocké (Firebase Storage), obligatoire à la création. */
    @NotBlank
    @Column(name = "document_justificatif_url", nullable = false)
    private String documentJustificatifUrl;

    /** Nom de fichier original, pour affichage côté admin. */
    @Column(name = "document_justificatif_nom")
    private String documentJustificatifNom;

    @Column(name = "document_soumis_le", nullable = false)
    private LocalDateTime documentSoumisLe = LocalDateTime.now();

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private StatutValidationEntreprise statutValidation = StatutValidationEntreprise.EN_ATTENTE;

    /** Renseigné au moment de la validation/rejet par un Super Admin. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "valide_par_id")
    private Utilisateur validePar;

    private LocalDateTime dateValidation;

    /** Motif de rejet, le cas échéant. */
    @Column(length = 1000)
    private String motifRejet;
}
