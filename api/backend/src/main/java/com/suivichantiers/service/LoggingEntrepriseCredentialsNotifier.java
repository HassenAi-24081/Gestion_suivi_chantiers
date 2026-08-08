package com.suivichantiers.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

/**
 * Implémentation par défaut : journalise les identifiants temporaires au
 * lieu de les envoyer. Voir {@link EntrepriseCredentialsNotifier} pour le
 * contexte — à remplacer par un envoi e-mail réel (ex.
 * spring-boot-starter-mail + JavaMailSender, ou un fournisseur
 * transactionnel comme SendGrid) avant mise en production, sans changer
 * DemandeEntrepriseService, qui ne dépend que de cette interface.
 */
@Service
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
