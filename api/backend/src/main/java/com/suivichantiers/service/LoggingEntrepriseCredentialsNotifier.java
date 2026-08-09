package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

/**
 * Implémentation par défaut : journalise les identifiants temporaires au
 * lieu de les envoyer. Active tant que {@code mail.enabled} n'est pas à
 * {@code true} (voir application.yml) — dès qu'un SMTP réel est configuré,
 * {@link JavaMailEntrepriseCredentialsNotifier} prend le relais
 * automatiquement, sans rien changer à DemandeEntrepriseService.
 */
@Service
@ConditionalOnProperty(name = "mail.enabled", havingValue = "false", matchIfMissing = true)
public class LoggingEntrepriseCredentialsNotifier implements EntrepriseCredentialsNotifier {

    private static final Logger log = LoggerFactory.getLogger(LoggingEntrepriseCredentialsNotifier.class);

    @Override
    public void envoyerIdentifiants(String email, String motDePasseTemporaire, String nomEntreprise) {
        log.info("[Compte entreprise approuvé] Identifiants temporaires pour {} (entreprise « {} ») : " +
                "mot de passe = {}. Aucun service d'e-mail n'est configuré : ces identifiants ne sont " +
                "visibles que dans ce journal serveur — voir EntrepriseCredentialsNotifier.",
                email, nomEntreprise, motDePasseTemporaire);
    }
}
