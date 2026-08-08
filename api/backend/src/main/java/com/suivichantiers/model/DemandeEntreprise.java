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
 * Entité DemandeEntreprise — dossier temporaire de demande de création
 * d'entreprise, déposé publiquement (app mobile ou web) avant toute
 * existence de l'Entreprise elle-même.
 *
 * Le cycle de vie est intentionnellement temporaire : à l'approbation par
 * un Super Admin (voir DemandeEntrepriseService#approuver), les
 * informations sont transférées vers une nouvelle Entreprise, un
 * Utilisateur ADMIN_ENTREPRISE est créé, puis cette demande est
 * supprimée. Un rejet, à l'inverse, conserve la demande (avec son motif)
 * pour traçabilité — aucune Entreprise ni Utilisateur n'est créé.
 *
 * Le statut de validation réutilise volontairement
 * {@link StatutValidationEntreprise} et le même schéma de champs
 * (validePar / dateValidation / motifRejet) que Entreprise, pour rester
 * cohérent avec le mécanisme de validation déjà en place plutôt que d'en
 * introduire un second.
 */
@Entity
@Table(name = "demande_entreprise")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class DemandeEntreprise {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // ---- Informations de l'entreprise à créer ----

    @NotBlank
    @Column(name = "nom_entreprise", nullable = false)
    private String nomEntreprise;

    private String adresse;

    private String telephone;

    @NotBlank
    @Column(name = "contact_email", nullable = false)
    private String contactEmail;

    // ---- Informations du responsable (futur ADMIN_ENTREPRISE) ----

    @NotBlank
    @Column(name = "responsable_nom", nullable = false)
    private String responsableNom;

    private String responsablePrenom;

    private String responsableNumero;

    @NotBlank
    @Column(name = "responsable_email", nullable = false)
    private String responsableEmail;

    // ---- Document justificatif d'autorisation ----
    // Même convention que Entreprise#documentJustificatifUrl : le fichier
    // est stocké hors base (Firebase Storage) et référencé ici par son URL.

    @NotBlank
    @Column(name = "document_justificatif_url", nullable = false)
    private String documentJustificatifUrl;

    @Column(name = "document_justificatif_nom")
    private String documentJustificatifNom;

    @Column(name = "date_creation", nullable = false, updatable = false)
    private LocalDateTime dateCreation = LocalDateTime.now();

    // ---- Statut / validation (réutilisation du mécanisme d'Entreprise) ----

    @Enumerated(EnumType.STRING)
    @Column(name = "statut_validation", nullable = false)
    private StatutValidationEntreprise statutValidation = StatutValidationEntreprise.EN_ATTENTE;

    /** Renseigné au moment de l'approbation/rejet par un Super Admin. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "valide_par_id")
    private Utilisateur validePar;

    private LocalDateTime dateValidation;

    /** Motif de rejet, le cas échéant. */
    @Column(name = "motif_rejet", length = 1000)
    private String motifRejet;
}
