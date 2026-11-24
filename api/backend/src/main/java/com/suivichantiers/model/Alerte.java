package com.suivichantiers.model;

import com.suivichantiers.model.enums.TypeAlerte;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Entité Alerte — champs alignés sur le modèle de données (§9.1) :
 * id, chantier_id, utilisateur_id (destinataire), type (retard/budget),
 * message, seuil, date_declenchement, statut_lu.
 *
 * Générée automatiquement par ChantierService selon les règles §12.2
 * (retard) et §12.3 (budget), puis notifiée par push (Firebase Cloud
 * Messaging, §8) au(x) destinataire(s) concerné(s) — §12.4.
 */
@Entity
@Table(name = "alertes")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class Alerte {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "chantier_id", nullable = false)
    private Chantier chantier;

    /** Destinataire de l'alerte (conducteur et/ou direction selon le type, §12.4). */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "utilisateur_id", nullable = false)
    private Utilisateur utilisateur;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private TypeAlerte type;

    /** Seuil ayant déclenché l'alerte (points de retard ou fraction de budget). */
    private Double seuil;

    @Column(length = 1000, nullable = false)
    private String message;

    @Column(name = "date_declenchement", nullable = false)
    private LocalDateTime dateDeclenchement = LocalDateTime.now();

    @Column(name = "statut_lu", nullable = false)
    private boolean lue = false;
}
