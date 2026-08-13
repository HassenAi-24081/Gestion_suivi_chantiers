-- =====================================================================
-- BuildTrack — Jetons de rafraîchissement (§16.1) : nouvelle table
-- `refresh_tokens`, support de POST /api/auth/refresh et /api/auth/logout.
--
-- Comme pour V2/V3/V4, ce projet n'utilise pas Flyway/Liquibase
-- (spring.jpa.hibernate.ddl-auto=update en dev, donc Hibernate crée déjà
-- cette table automatiquement au démarrage à partir de l'entité
-- com.suivichantiers.model.RefreshToken). Ce script sert de référence
-- explicite pour appliquer la même évolution en production.
--
-- Aucune migration de données existantes n'est nécessaire : il s'agit
-- d'une table entièrement nouvelle, vide au déploiement (les sessions déjà
-- ouvertes avant cette évolution redemanderont simplement une connexion,
-- puisque l'ancien contrat de réponse `{ utilisateur, token }` n'exposait
-- pas de jeton de rafraîchissement).
-- =====================================================================

CREATE TABLE IF NOT EXISTS refresh_tokens (
    id              BIGSERIAL PRIMARY KEY,
    utilisateur_id  BIGINT NOT NULL REFERENCES utilisateurs(id),
    token_hash      VARCHAR(64) NOT NULL UNIQUE, -- empreinte SHA-256 du jeton brut ; jamais le jeton lui-même
    date_expiration TIMESTAMP NOT NULL,
    revoque         BOOLEAN NOT NULL DEFAULT FALSE,
    date_creation   TIMESTAMP NOT NULL DEFAULT now()
);

-- Recherche systématique par empreinte à chaque appel /auth/refresh et
-- /auth/logout (voir RefreshTokenService#valider/revoquer).
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_token_hash ON refresh_tokens(token_hash);

-- Révocation groupée de toutes les sessions d'un utilisateur (déconnexion
-- de tous les appareils, réinitialisation de mot de passe — voir
-- AuthService#reinitialiserMotDePasse).
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_utilisateur_id ON refresh_tokens(utilisateur_id);

-- Maintenance recommandée en production (pas de tâche planifiée dans ce
-- projet à ce stade) : purger périodiquement les jetons expirés ou
-- révoqués depuis longtemps, la table ne faisant que croître sinon.
-- Exemple, à exécuter régulièrement (ex. tâche cron mensuelle) :
--   DELETE FROM refresh_tokens
--   WHERE revoque = TRUE OR date_expiration < now() - INTERVAL '30 days';
