package com.suivichantiers.security;

import com.suivichantiers.model.Chantier;
import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Component;

/**
 * Cloisonnement multi-entreprise (isolation stricte des données, cf. cahier
 * des charges) : vérifie, indépendamment des permissions par rôle
 * (@PreAuthorize sur les contrôleurs), qu'une ressource appartient bien à
 * l'entreprise de l'utilisateur authentifié.
 *
 * C'est cette couche — appliquée dans chaque service, jamais seulement côté
 * Flutter — qui empêche un utilisateur de l'entreprise A d'accéder aux
 * chantiers/tâches/rapports/photos/dépenses/alertes/utilisateurs de
 * l'entreprise B via un appel direct à l'API (id deviné ou énuméré), même
 * s'il détient par ailleurs la permission générique nécessaire pour ce
 * type d'action (ex. CHANTIERS_CONSULTER n'autorise que la consultation
 * des chantiers de SA PROPRE entreprise).
 *
 * Le Super Admin (RoleType#SUPER_ADMIN, sans entreprise de rattachement —
 * voir Utilisateur#entreprise) gère la plateforme au global et n'est donc
 * jamais soumis à cette vérification.
 *
 * Toute vérification échoue "fermé" (AccessDeniedException -> HTTP 403,
 * voir GlobalExceptionHandler) dès que l'un des deux côtés (ressource ou
 * utilisateur) n'a pas d'entreprise déterminée, plutôt que de laisser
 * passer par défaut.
 */
@Component
public class EntrepriseGuard {

    private static final String MESSAGE = "Cette ressource n'appartient pas à votre entreprise.";

    /** @return true si l'utilisateur authentifié est Super Admin (accès plateforme, non limité à une entreprise). */
    public boolean estSuperAdmin(AuthenticatedUser utilisateur) {
        return utilisateur != null && utilisateur.getRole() == RoleType.SUPER_ADMIN;
    }

    /**
     * Vérifie que l'entreprise donnée est bien celle de l'utilisateur
     * authentifié, ou que ce dernier est Super Admin. Lève
     * {@link AccessDeniedException} (-> HTTP 403) dans tous les autres cas,
     * y compris si l'une des deux entreprises est indéterminée.
     */
    public void verifierEntreprise(Long entrepriseId, AuthenticatedUser utilisateur) {
        if (utilisateur == null) {
            throw new AccessDeniedException(MESSAGE);
        }
        if (estSuperAdmin(utilisateur)) {
            return;
        }
        if (entrepriseId == null || !entrepriseId.equals(utilisateur.getEntrepriseId())) {
            throw new AccessDeniedException(MESSAGE);
        }
    }

    public void verifierEntreprise(Entreprise entreprise, AuthenticatedUser utilisateur) {
        verifierEntreprise(entreprise != null ? entreprise.getId() : null, utilisateur);
    }

    /** Un chantier doit appartenir à l'entreprise de l'appelant (ou l'appelant est Super Admin). */
    public void verifierChantier(Chantier chantier, AuthenticatedUser utilisateur) {
        Long entrepriseId = chantier != null && chantier.getEntreprise() != null
                ? chantier.getEntreprise().getId()
                : null;
        verifierEntreprise(entrepriseId, utilisateur);
    }

    /** L'utilisateur cible doit appartenir à la même entreprise que l'appelant (ou l'appelant est Super Admin). */
    public void verifierUtilisateurCible(Utilisateur cible, AuthenticatedUser utilisateur) {
        Long entrepriseId = cible != null && cible.getEntreprise() != null
                ? cible.getEntreprise().getId()
                : null;
        verifierEntreprise(entrepriseId, utilisateur);
    }

    /** @return true si l'id correspond à l'utilisateur authentifié lui-même. */
    public boolean estSoiMeme(Long utilisateurId, AuthenticatedUser utilisateur) {
        return utilisateur != null && utilisateur.estAuteur(utilisateurId);
    }
}
