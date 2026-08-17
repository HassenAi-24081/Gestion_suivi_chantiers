-- =====================================================================
-- BuildTrack — Jetons de réinitialisation de mot de passe : nouvelle
-- table `password_reset_tokens`, support de la séparation en 3 étapes du
-- parcours « Mot de passe oublié » :
--   1. POST /api/auth/mot-de-passe-oublie          (email)
--   2. POST /api/auth/verifier-code-reinitialisation (email, code) -> resetToken
--   3. POST /api/auth/reinitialiser-mot-de-passe    (resetToken, nouveauMotDePasse)
--
-- Auparavant, les étapes 2 et 3 étaient fusionnées (le code ET le nouveau
-- mot de passe étaient soumis ensemble à /reinitialiser-mot-de-passe).
-- Cette table matérialise désormais la preuve « code déjà vérifié » sous
-- la forme d'un jeton opaque à courte durée de vie et à usage unique,
-- pour que l'écran « Nouveau mot de passe » n'ait plus jamais à
-- re-manipuler ni le code ni l'email — voir PasswordResetTokenService et
-- le modèle com.suivichantiers.model.PasswordResetToken.
--
-- Comme pour V2..V5, ce projet n'utilise pas Flyway/Liquibase
-- (spring.jpa.hibernate.ddl-auto=update en dev, donc Hibernate crée déjà
-- cette table automatiquement au démarrage). Ce script sert de référence
-- explicite pour appliquer la même évolution en production.
-- =====================================================================

CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id              BIGSERIAL PRIMARY KEY,
    utilisateur_id  BIGINT NOT NULL REFERENCES utilisateurs(id),
    token_hash      VARCHAR(64) NOT NULL UNIQUE, -- empreinte SHA-256 du jeton brut ; jamais le jeton lui-même
    date_expiration TIMESTAMP NOT NULL,
    utilise         BOOLEAN NOT NULL DEFAULT FALSE,
    date_creation   TIMESTAMP NOT NULL DEFAULT now()
);

-- Recherche systématique par empreinte à chaque appel
-- /auth/reinitialiser-mot-de-passe (voir PasswordResetTokenService#validerEtConsommer).
CREATE INDEX IF NOT EXISTS idx_password_reset_tokens_token_hash ON password_reset_tokens(token_hash);

-- Invalidation groupée des jetons d'un utilisateur (nouvelle demande
-- « mot de passe oublié » avant d'avoir terminé un parcours précédent —
-- voir PasswordResetTokenService#creer).
CREATE INDEX IF NOT EXISTS idx_password_reset_tokens_utilisateur_id ON password_reset_tokens(utilisateur_id);

-- Maintenance recommandée en production (pas de tâche planifiée dans ce
-- projet à ce stade) : purger périodiquement les jetons expirés ou déjà
-- utilisés, la table ne faisant que croître sinon.
-- Exemple, à exécuter régulièrement (ex. tâche cron mensuelle) :
--   DELETE FROM password_reset_tokens
--   WHERE utilise = TRUE OR date_expiration < now() - INTERVAL '30 days';
