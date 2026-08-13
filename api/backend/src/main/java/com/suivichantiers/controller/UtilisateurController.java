package com.suivichantiers.controller;

import com.suivichantiers.dto.ModifierProfilRequest;
import com.suivichantiers.dto.UtilisateurDetailDto;
import com.suivichantiers.dto.UtilisateurDto;
import com.suivichantiers.dto.UtilisateurRequest;
import com.suivichantiers.security.AuthenticatedUser;
import com.suivichantiers.service.UtilisateurService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Deux niveaux d'accès distincts, à ne pas confondre :
 * <ul>
 *   <li>{@link #creer}/{@link #lister}/{@link #mettreAJour}/{@link #supprimer} —
 *   gestion des comptes (page "Utilisateurs"), réservée à l'Admin
 *   Entreprise et au Super Admin (ENTREPRISE_UTILISATEURS_GERER /
 *   UTILISATEURS_GERER_GLOBAL).</li>
 *   <li>{@link #listerEquipe} — annuaire en lecture seule, ouvert à tout
 *   rôle disposant de EQUIPE_CONSULTER (tous les rôles internes à
 *   l'entreprise), pour les écrans Planning/Tâches/Équipe qui doivent
 *   simplement résoudre un nom à partir d'un id sans pouvoir gérer les
 *   comptes.</li>
 * </ul>
 * Dans les deux cas, l'isolation multi-entreprise (chaque Admin Entreprise
 * ou membre d'équipe ne voit que les utilisateurs de sa propre entreprise)
 * est appliquée dans UtilisateurService, pas seulement ici — voir
 * security.EntrepriseGuard.
 *
 * GET /{id} n'a volontairement PAS de @PreAuthorize par permission : tout
 * utilisateur authentifié doit pouvoir consulter SA PROPRE fiche ("User
 * Profile"), quel que soit son rôle. Le contrôle d'accès fin (soi-même, ou
 * Admin Entreprise de la même entreprise, ou Super Admin) est appliqué
 * dans UtilisateurService#verifierAccesLecture.
 */
@RestController
@RequestMapping("/api/utilisateurs")
public class UtilisateurController {

    private final UtilisateurService utilisateurService;

    public UtilisateurController(UtilisateurService utilisateurService) {
        this.utilisateurService = utilisateurService;
    }

    /**
     * Écran "Profil" (self-service) : renvoie la fiche de l'utilisateur
     * authentifié lui-même. Chemin littéral "/moi", donc prioritaire sur
     * "/{id}" pour toute requête Spring MVC — pas de conflit possible avec
     * un id numérique.
     */
    @GetMapping("/moi")
    public UtilisateurDetailDto monProfil(@AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return utilisateurService.obtenirDetail(utilisateur.getId(), utilisateur);
    }

    /** "Modifier mes informations" — voir UtilisateurService#modifierMonProfil. */
    @PutMapping("/moi")
    public UtilisateurDto modifierMonProfil(@Valid @RequestBody ModifierProfilRequest request,
                                             @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return utilisateurService.modifierMonProfil(utilisateur, request);
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @GetMapping
    public List<UtilisateurDto> lister(@AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return utilisateurService.listerTous(utilisateur);
    }

    /**
     * Annuaire en lecture seule de l'entreprise — alimente les écrans
     * Planning (Gantt), Tâches et Équipe, qui ont besoin des noms des
     * collègues pour afficher les responsables assignés mais n'ont pas
     * vocation à gérer les comptes (voir Permission#EQUIPE_CONSULTER,
     * distinct de ENTREPRISE_UTILISATEURS_GERER/UTILISATEURS_GERER_GLOBAL
     * utilisés par {@link #lister}). Même portée multi-entreprise que
     * {@link #lister} (UtilisateurService#listerTous applique déjà
     * l'isolation via EntrepriseGuard) : chemin littéral "/equipe", donc
     * prioritaire sur "/{id}" comme "/moi" ci-dessus.
     */
    @PreAuthorize("hasAuthority('EQUIPE_CONSULTER')")
    @GetMapping("/equipe")
    public List<UtilisateurDto> listerEquipe(@AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return utilisateurService.listerTous(utilisateur);
    }

    @GetMapping("/{id}")
    public UtilisateurDetailDto obtenir(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return utilisateurService.obtenirDetail(id, utilisateur);
    }

    /**
     * Création d'un utilisateur par un Admin Entreprise (ou un Super
     * Admin) — DISTINCTE de POST /api/auth/register (AuthController), qui
     * reste l'auto-inscription publique. Cette route-ci :
     * <ul>
     *   <li>exige d'être déjà authentifié avec la permission de gestion
     *   des utilisateurs (jamais accessible anonymement) ;</li>
     *   <li>ne renvoie que le profil créé, sans jeton JWT — la session de
     *   l'appelant (l'Admin Entreprise) n'est donc jamais remplacée par
     *   celle du nouvel utilisateur, contrairement à l'ancien comportement
     *   qui réutilisait /auth/register depuis l'app mobile ;</li>
     *   <li>génère elle-même un mot de passe temporaire sécurisé (voir
     *   UtilisateurService#creer) et déclenche l'e-mail de bienvenue,
     *   plutôt que d'accepter un mot de passe fourni par l'appelant.</li>
     * </ul>
     */
    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @PostMapping
    public ResponseEntity<UtilisateurDto> creer(@Valid @RequestBody UtilisateurRequest request,
                                                 @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(utilisateurService.creer(request, utilisateur));
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @PutMapping("/{id}")
    public UtilisateurDto mettreAJour(@PathVariable Long id, @Valid @RequestBody UtilisateurRequest request,
                                       @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        return utilisateurService.mettreAJour(id, request, utilisateur);
    }

    @PreAuthorize("hasAnyAuthority('ENTREPRISE_UTILISATEURS_GERER','UTILISATEURS_GERER_GLOBAL')")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> supprimer(@PathVariable Long id, @AuthenticationPrincipal AuthenticatedUser utilisateur) {
        utilisateurService.supprimer(id, utilisateur);
        return ResponseEntity.noContent().build();
    }
}

