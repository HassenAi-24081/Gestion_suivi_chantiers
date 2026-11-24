package com.suivichantiers.service;

/**
 * Canal d'envoi des identifiants temporaires au responsable d'une
 * entreprise, une fois sa demande approuvée par le Super Admin (voir
 * DemandeEntrepriseService#approuver). Interface volontairement minimale
 * pour rester indépendante du canal réel (e-mail, SMS...) — même logique
 * que {@link PasswordResetNotifier}.
 */
public interface EntrepriseCredentialsNotifier {
    void envoyerIdentifiants(String email, String motDePasseTemporaire, String nomEntreprise);
}
