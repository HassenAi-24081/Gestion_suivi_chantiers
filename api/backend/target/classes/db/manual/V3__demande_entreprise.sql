-- =====================================================================
-- BuildTrack — Évolution du schéma : table demande_entreprise, dossier
-- temporaire de demande de création d'entreprise (workflow d'inscription
-- en deux temps : dépôt public -> approbation/rejet par le Super Admin).
--
-- Comme pour V2, ce projet n'utilise pas Flyway/Liquibase
-- (spring.jpa.hibernate.ddl-auto = update en dev, donc Hibernate crée
-- déjà la table automatiquement). Ce script sert de référence explicite
-- pour appliquer la même évolution en production.
-- =====================================================================

CREATE TABLE IF NOT EXISTS demande_entreprise (
    id                          BIGSERIAL PRIMARY KEY,
    nom_entreprise              VARCHAR(255) NOT NULL,
    adresse                     VARCHAR(255),
    telephone                   VARCHAR(255),
    contact_email               VARCHAR(255) NOT NULL,
    responsable_nom             VARCHAR(255) NOT NULL,
    responsable_prenom          VARCHAR(255),
    responsable_numero          VARCHAR(255),
    responsable_email           VARCHAR(255) NOT NULL,
    document_justificatif_url   VARCHAR(255) NOT NULL,
    document_justificatif_nom   VARCHAR(255),
    date_creation               TIMESTAMP NOT NULL DEFAULT now(),
    statut_validation           VARCHAR(20) NOT NULL DEFAULT 'EN_ATTENTE',
    valide_par_id               BIGINT REFERENCES utilisateurs(id),
    date_validation             TIMESTAMP,
    motif_rejet                 VARCHAR(1000)
);

-- =====================================================================
-- NOTE — cycle de vie temporaire :
-- Une ligne EN_ATTENTE est soit supprimée (approbation réussie : voir
-- DemandeEntrepriseService#approuver, qui crée l'Entreprise et le compte
-- ADMIN_ENTREPRISE dans la même transaction avant de supprimer la
-- demande), soit conservée avec statut REJETEE et motif_rejet renseigné
-- (rejet, pour traçabilité). Aucun mot de passe n'est jamais stocké dans
-- cette table : le mot de passe temporaire n'existe qu'en mémoire le
-- temps de sa génération, son hachage bcrypt (colonne
-- utilisateurs.mot_de_passe) et son envoi par e-mail.
-- =====================================================================
