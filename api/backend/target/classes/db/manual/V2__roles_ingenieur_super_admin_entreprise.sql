-- =====================================================================
-- BuildTrack — Évolution du schéma : rôles Ingénieur / Super Admin,
-- permissions par rôle, et entité Entreprise avec document justificatif.
--
-- Ce projet n'utilise pas Flyway/Liquibase (spring.jpa.hibernate.ddl-auto
-- = update en dev, donc Hibernate crée déjà les nouvelles tables et
-- colonnes automatiquement). Ce script sert de référence explicite pour
-- appliquer la même évolution en production, et surtout pour l'étape que
-- ddl-auto=update NE FAIT PAS : la migration des données existantes.
-- Exécuter ces requêtes UNE FOIS, dans l'ordre, avant de déployer le
-- nouveau JAR sur une base contenant déjà des données.
-- =====================================================================

-- 1) Renommage du rôle DIRECTION -> ADMIN_ENTREPRISE (RoleType a été
--    renommé côté Java ; sans cette étape, les utilisateurs existants
--    avec ce rôle référenceraient une valeur d'enum qui n'existe plus).
UPDATE roles SET nom = 'ADMIN_ENTREPRISE' WHERE nom = 'DIRECTION';

-- 2) Nouveaux rôles (créés aussi automatiquement au démarrage par
--    RolePermissionInitializer si absents ; explicite ici pour la
--    traçabilité du schéma).
INSERT INTO roles (nom) VALUES ('INGENIEUR')  ON CONFLICT (nom) DO NOTHING;
INSERT INTO roles (nom) VALUES ('SUPER_ADMIN') ON CONFLICT (nom) DO NOTHING;

-- 3) Table entreprises.
CREATE TABLE IF NOT EXISTS entreprises (
    id                          BIGSERIAL PRIMARY KEY,
    nom                         VARCHAR(255) NOT NULL,
    adresse                     VARCHAR(255),
    telephone                   VARCHAR(255),
    email                       VARCHAR(255),
    date_creation               TIMESTAMP NOT NULL DEFAULT now(),
    document_justificatif_url   VARCHAR(255) NOT NULL,
    document_justificatif_nom   VARCHAR(255),
    document_soumis_le          TIMESTAMP NOT NULL DEFAULT now(),
    statut_validation           VARCHAR(20) NOT NULL DEFAULT 'EN_ATTENTE',
    valide_par_id               BIGINT REFERENCES utilisateurs(id),
    date_validation             TIMESTAMP,
    motif_rejet                 VARCHAR(1000)
);

-- 4) Rattachement d'un utilisateur à une entreprise (NULL uniquement pour
--    SUPER_ADMIN).
ALTER TABLE utilisateurs ADD COLUMN IF NOT EXISTS entreprise_id BIGINT REFERENCES entreprises(id);

-- 5) Table de permissions par rôle (ElementCollection JPA).
CREATE TABLE IF NOT EXISTS role_permissions (
    role_id     BIGINT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission  VARCHAR(50) NOT NULL,
    PRIMARY KEY (role_id, permission)
);

-- =====================================================================
-- NOTE — utilisateurs existants sans entreprise :
-- Utilisateur.entreprise n'a PAS de contrainte NOT NULL en base (Hibernate
-- ne la génère pas rétroactivement sur une colonne ajoutée), pour ne pas
-- bloquer le démarrage sur les lignes existantes. La règle "obligatoire
-- sauf pour SUPER_ADMIN" est appliquée au niveau applicatif (AuthService,
-- UtilisateurService). Si vous voulez la forcer aussi en base une fois les
-- données historiques nettoyées :
--
--   ALTER TABLE utilisateurs ADD CONSTRAINT chk_entreprise_ou_super_admin
--     CHECK (
--       entreprise_id IS NOT NULL
--       OR role_id IN (SELECT id FROM roles WHERE nom = 'SUPER_ADMIN')
--     );
-- =====================================================================
