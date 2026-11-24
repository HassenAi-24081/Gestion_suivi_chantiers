-- =====================================================================
-- BuildTrack — Ajout du conducteur de travaux obligatoire sur chantiers.
--
-- Comme pour V2/V3/V4, ce projet n'utilise pas Flyway/Liquibase
-- (spring.jpa.hibernate.ddl-auto=update en dev, donc Hibernate ajoute déjà
-- la colonne `conducteur_id` sur `chantiers` automatiquement au
-- démarrage). Ce script sert de référence explicite pour appliquer la
-- même évolution en production, et surtout pour l'étape que
-- ddl-auto=update NE FAIT PAS : la migration des données existantes.
--
-- Contexte : chaque chantier doit désormais obligatoirement avoir un
-- conducteur de travaux responsable (Chantier#conducteur, voir
-- ChantierRequest#conducteurId). C'est ce champ — et non plus
-- uniquement l'équipe générique (`chantier_affectation`) — qui détermine
-- les chantiers visibles par un utilisateur de rôle CONDUCTEUR (voir
-- ChantierService#listerTous).
--
-- Exécuter ces requêtes UNE FOIS, dans l'ordre, avant de déployer le
-- nouveau JAR sur une base contenant déjà des chantiers.
-- =====================================================================

-- 1) Ajout de la colonne, nullable dans un premier temps (impossible de la
--    poser NOT NULL tant que les lignes existantes n'ont pas de valeur).
ALTER TABLE chantiers ADD COLUMN IF NOT EXISTS conducteur_id BIGINT;

-- 2) Rétro-déduction du conducteur de chaque chantier existant à partir
--    du premier membre de son équipe qui a effectivement le rôle
--    CONDUCTEUR. À adapter si votre déploiement a une autre source de
--    vérité pour les données historiques (ex. attribution manuelle
--    connue par ailleurs).
UPDATE chantiers c
SET conducteur_id = (
    SELECT u.id
    FROM chantier_affectation ca
    JOIN utilisateurs u ON u.id = ca.utilisateur_id
    JOIN roles r ON r.id = u.role_id
    WHERE ca.chantier_id = c.id
      AND r.nom = 'CONDUCTEUR'
    LIMIT 1
)
WHERE c.conducteur_id IS NULL;

-- 3) Contrôle manuel obligatoire : tout chantier encore sans conducteur à
--    ce stade (aucun membre d'équipe de rôle CONDUCTEUR) doit être
--    rattaché à la main avant l'étape 4, sous peine de blocage de la
--    contrainte NOT NULL. Exemple de vérification :
--    SELECT id, nom FROM chantiers WHERE conducteur_id IS NULL;

-- 4) Contraintes finales : NOT NULL + clé étrangère + index (les listages
--    filtrés par conducteur, cœur de la visibilité restreinte du rôle
--    CONDUCTEUR, filtrent tous sur cette colonne).
ALTER TABLE chantiers ALTER COLUMN conducteur_id SET NOT NULL;
ALTER TABLE chantiers
    ADD CONSTRAINT fk_chantiers_conducteur
    FOREIGN KEY (conducteur_id) REFERENCES utilisateurs(id);
CREATE INDEX IF NOT EXISTS idx_chantiers_conducteur_id ON chantiers(conducteur_id);
