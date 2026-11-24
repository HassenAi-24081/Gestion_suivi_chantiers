package com.suivichantiers.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Entité Photo — champs alignés sur le modèle de données (§9.1) :
 * id, chantier_id, rapport_id, tâche_id, url, coordonnées_GPS,
 * horodatage, annotations.
 *
 * Stockage du fichier lui-même délégué à Firebase Storage (§8) ; `url`
 * référence l'objet distant.
 */
@Entity
@Table(name = "photos")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Photo {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "chantier_id", nullable = false)
    private Chantier chantier;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "rapport_id", nullable = false)
    private RapportJournalier rapport;

    /** Optionnelle : une photo peut être rattachée à une tâche spécifique. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "tache_id")
    private Tache tache;

    @Column(nullable = false)
    private String url;

    private Double latitude;
    private Double longitude;

    @Column(nullable = false)
    private LocalDateTime horodatage = LocalDateTime.now();

    /** Annotations ajoutées avant envoi (flèches, texte) — stockées en JSON simple. */
    @ElementCollection
    @CollectionTable(name = "photo_annotations", joinColumns = @JoinColumn(name = "photo_id"))
    @Column(name = "annotation", length = 500)
    private List<String> annotations = new ArrayList<>();

    /** Identifiant généré côté client au moment de l'écriture locale hors
     * ligne, utilisé pour dédupliquer les envois de la file de synchronisation (§10.1) —
     * même principe que RapportJournalier#idClientSync. */
    @Column(name = "id_client_sync", unique = true)
    private String idClientSync;
}
