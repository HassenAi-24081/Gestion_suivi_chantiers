package com.suivichantiers.config;

import com.suivichantiers.model.Role;
import com.suivichantiers.model.enums.Permission;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.RoleRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

import java.util.EnumSet;
import java.util.Map;
import java.util.Set;

import static com.suivichantiers.model.enums.Permission.*;
import static com.suivichantiers.model.enums.RoleType.*;

/**
 * Crée/complète au démarrage les 6 rôles applicatifs et leur affecte le
 * jeu de permissions par défaut ci-dessous (table role_permissions).
 * Le projet n'utilise pas Flyway/Liquibase (ddl-auto=update) : cet
 * initialiseur tient donc lieu de "seed" pour les rôles et permissions.
 *
 * Ajuster PERMISSIONS_PAR_DEFAUT ci-dessous ne fait qu'AJOUTER les
 * permissions manquantes à chaque démarrage ; les permissions retirées
 * manuellement en base (via l'admin web, une fois cet écran construit)
 * ne sont pas réintroduites à moins d'être encore présentes ici.
 */
@Component
@Order(1)
public class RolePermissionInitializer implements CommandLineRunner {

    private static final Map<RoleType, Set<Permission>> PERMISSIONS_PAR_DEFAUT = Map.of(
            SUPER_ADMIN, EnumSet.of(
                    PLATEFORME_GERER, ENTREPRISES_GERER, ENTREPRISES_VALIDER, UTILISATEURS_GERER_GLOBAL,
                    CHANTIERS_CONSULTER, CHANTIERS_GERER, ALERTES_CONSULTER, EQUIPE_CONSULTER
            ),
            ADMIN_ENTREPRISE, EnumSet.of(
                    ENTREPRISE_UTILISATEURS_GERER, ENTREPRISE_PROJETS_GERER,
                    CHANTIERS_CONSULTER, CHANTIERS_GERER, TACHES_CONSULTER, TACHES_GERER,
                    RAPPORTS_CONSULTER, RAPPORTS_VALIDER, DEPENSES_VALIDER, BUDGET_CONSULTER,
                    ALERTES_CONSULTER, EQUIPE_CONSULTER
            ),
            CONDUCTEUR, EnumSet.of(
                    CHANTIERS_CONSULTER, TACHES_CONSULTER, TACHES_GERER,
                    RAPPORTS_CONSULTER, RAPPORTS_VALIDER, PHOTOS_GERER, DEPENSES_CREER,
                    BUDGET_CONSULTER, ALERTES_CONSULTER, EQUIPE_CONSULTER
            ),
            // CHEF_CHANTIER : ALERTES_CONSULTER et EQUIPE_CONSULTER ajoutés — ce rôle
            // a accès aux mêmes écrans Planning/Alertes que CONDUCTEUR et INGENIEUR
            // dans l'app mobile (voir AccueilScreen/ChantierDetailScreen, onglets
            // communs à tous les rôles de terrain) ; il lui manquait ces deux
            // permissions, provoquant un refus d'accès (403) bien que l'écran lui
            // soit destiné. Contrairement à CONDUCTEUR, ce rôle ne peut pas créer de
            // dépense (DEPENSES_CREER) ni consulter le budget (BUDGET_CONSULTER),
            // réservés à ADMIN_ENTREPRISE / CONDUCTEUR — voir DepenseController.
            CHEF_CHANTIER, EnumSet.of(
                    CHANTIERS_CONSULTER, TACHES_CONSULTER, RAPPORTS_CONSULTER, RAPPORTS_CREER,
                    PHOTOS_GERER, ALERTES_CONSULTER, EQUIPE_CONSULTER
            ),
            INGENIEUR, EnumSet.of(
                    CHANTIERS_CONSULTER, TACHES_CONSULTER, TACHES_GERER,
                    RAPPORTS_CONSULTER, RAPPORTS_CREER, PHOTOS_GERER, ALERTES_CONSULTER,
                    EQUIPE_CONSULTER
            ),
            // CLIENT : accès volontairement limité à la consultation des chantiers
            // (avancement, photos) — pas de visibilité sur le planning interne des
            // tâches, les rapports journaliers, le budget (BUDGET_CONSULTER
            // réservé à ADMIN_ENTREPRISE / CONDUCTEUR), l'annuaire de l'entreprise
            // ni les alertes internes. Voir AccueilScreen côté mobile pour le
            // masquage cohérent des onglets correspondants.
            CLIENT, EnumSet.of(
                    CHANTIERS_CONSULTER
            )
    );

    private final RoleRepository roleRepository;

    public RolePermissionInitializer(RoleRepository roleRepository) {
        this.roleRepository = roleRepository;
    }

    @Override
    public void run(String... args) {
        PERMISSIONS_PAR_DEFAUT.forEach((type, permissions) -> {
            Role role = roleRepository.findByNom(type).orElseGet(() -> {
                Role r = new Role();
                r.setNom(type);
                return r;
            });
            role.getPermissions().addAll(permissions);
            roleRepository.save(role);
        });
    }
}
