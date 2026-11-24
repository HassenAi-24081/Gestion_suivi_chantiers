-- =====================================================================
-- BuildTrack — Isolation stricte des données multi-entreprise :
-- rattachement de chaque chantier à une entreprise propriétaire.
--
-- Comme pour V2/V3, ce projet n'utilise pas Flyway/Liquibase
-- (spring.jpa.hibernate.ddl-auto=update en dev, donc Hibernate ajoute déjà
-- la colonne `entreprise_id` sur `chantiers` automatiquement au démarrage).
-- Ce script sert de référence explicite pour appliquer la même évolution
-- en production, et surtout pour l'étape que ddl-auto=update NE FAIT PAS :
-- la migration des données existantes.
--
-- Contexte : avant cette évolution, `chantiers` n'avait aucun lien direct
-- vers `entreprises`. Un chantier n'était rattaché à une entreprise que de
-- façon indirecte, via les utilisateurs de son équipe — ce qui ne
-- garantissait aucune isolation stricte des données entre entreprises
-- (un chantier sans équipe, ou avec des membres mal répartis, n'avait
-- tout simplement pas de périmètre d'entreprise déterminable). La colonne
-- `entreprise_id` (NOT NULL) devient désormais la source de vérité unique
-- du périmètre d'un chantier, et donc — par transitivité via leur
-- chantier de rattachement — de ses tâches, rapports journaliers,
-- photos, dépenses et alertes.
--
-- Exécuter ces requêtes UNE FOIS, dans l'ordre, avant de déployer le
-- nouveau JAR sur une base contenant déjà des données.
-- =====================================================================

-- 1) Ajout de la colonne, nullable dans un premier temps (impossible de la
--    poser NOT NULL tant que les lignes existantes n'ont pas de valeur).
ALTER TABLE chantiers ADD COLUMN IF NOT EXISTS entreprise_id BIGINT;

-- 2) Rétro-déduction de l'entreprise de chaque chantier existant à partir
--    du premier membre de son équipe qui appartient effectivement à une
--    entreprise (table de jointure chantier_affectation créée par
--    @ManyToMany Chantier#equipe). À adapter si votre déploiement a une
--    autre source de vérité pour les données historiques (ex. import
--    manuel connu par ailleurs).
UPDATE chantiers c
SET entreprise_id = (
    SELECT u.entreprise_id
    FROM chantier_affectation ca
    JOIN utilisateurs u ON u.id = ca.utilisateur_id
    WHERE ca.chantier_id = c.id
      AND u.entreprise_id IS NOT NULL
    LIMIT 1
)
WHERE c.entreprise_id IS NULL;

-- 3) Contrôle manuel obligatoire : tout chantier encore sans entreprise à
--    ce stade (équipe vide, ou entièrement composée d'utilisateurs déjà
--    orphelins) doit être rattaché à la main avant l'étape 4, sous peine
--    de blocage de la contrainte NOT NULL. Exemple de vérification :
--    SELECT id, nom FROM chantiers WHERE entreprise_id IS NULL;

-- 4) Contraintes finales : NOT NULL + clé étrangère + index (les listages
--    par entreprise, cœur de l'isolation multi-tenant, filtrent tous sur
--    cette colonne — voir ChantierRepository#findByEntreprise_Id).
ALTER TABLE chantiers ALTER COLUMN entreprise_id SET NOT NULL;
ALTER TABLE chantiers
    ADD CONSTRAINT fk_chantiers_entreprise
    FOREIGN KEY (entreprise_id) REFERENCES entreprises(id);
CREATE INDEX IF NOT EXISTS idx_chantiers_entreprise_id ON chantiers(entreprise_id);
