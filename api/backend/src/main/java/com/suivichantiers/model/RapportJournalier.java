package com.suivichantiers.model;

import com.suivichantiers.model.enums.StatutSynchronisation;
import com.suivichantiers.model.enums.StatutValidationRapport;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDate;

/**
 * Entité Rapport journalier — champs alignés sur le modèle de données (§9.1) :
 * id, chantier_id, utilisateur_id, date, météo, effectif, incidents,
 * observations, signature, statut_synchronisation.
 *
 * Règle §12.5 : un rapport signé (signe = true) est immuable côté service —
 * toute correction doit passer par un avenant explicite, jamais une
 * modification en place.
 */
@Entity
@Table(name = "rapports_journaliers")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class RapportJournalier {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "chantier_id", nullable = false)
    private Chantier chantier;

    /** Auteur du rapport — chef de chantier. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "utilisateur_id", nullable = false)
    private Utilisateur utilisateur;

    @Column(nullable = false)
    private LocalDate date;

    private String meteo;

    private Integer effectif;

    @Column(length = 4000)
    private String incidents;

    @Column(length = 4000)
    private String observations;

    /** Signature électronique — présence de ce champ = rapport verrouillé. */
    @Lob
    private byte[] signature;

    @Column(nullable = false)
    private boolean signe = false;

    @Enumerated(EnumType.STRING)
    @Column(name = "statut_synchronisation", nullable = false)
    private StatutSynchronisation statutSynchronisation = StatutSynchronisation.SYNCED;

    @Enumerated(EnumType.STRING)
    @Column(name = "statut_validation", nullable = false)
    private StatutValidationRapport statutValidation = StatutValidationRapport.BROUILLON;

    @Column(name = "avancement_du_jour")
    private Double avancementDuJour = 0.0;

    /** Identifiant généré côté client au moment de l'écriture locale hors
     * ligne, utilisé pour dédupliquer les envois de la file de synchronisation (§10.1). */
    @Column(name = "id_client_sync", unique = true)
    private String idClientSync;
}
