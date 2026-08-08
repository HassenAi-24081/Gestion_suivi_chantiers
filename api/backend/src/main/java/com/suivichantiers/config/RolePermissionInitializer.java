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
                    CHANTIERS_CONSULTER, CHANTIERS_GERER, ALERTES_CONSULTER
            ),
            ADMIN_ENTREPRISE, EnumSet.of(
                    ENTREPRISE_UTILISATEURS_GERER, ENTREPRISE_PROJETS_GERER,
                    CHANTIERS_CONSULTER, CHANTIERS_GERER, TACHES_CONSULTER, TACHES_GERER,
                    RAPPORTS_CONSULTER, RAPPORTS_VALIDER, DEPENSES_VALIDER, ALERTES_CONSULTER
            ),
            CONDUCTEUR, EnumSet.of(
                    CHANTIERS_CONSULTER, TACHES_CONSULTER, TACHES_GERER,
                    RAPPORTS_CONSULTER, RAPPORTS_VALIDER, PHOTOS_GERER, DEPENSES_CREER, ALERTES_CONSULTER
            ),
            CHEF_CHANTIER, EnumSet.of(
                    CHANTIERS_CONSULTER, TACHES_CONSULTER, RAPPORTS_CONSULTER, RAPPORTS_CREER,
                    PHOTOS_GERER, DEPENSES_CREER
            ),
            INGENIEUR, EnumSet.of(
                    CHANTIERS_CONSULTER, TACHES_CONSULTER, TACHES_GERER,
                    RAPPORTS_CONSULTER, RAPPORTS_CREER, PHOTOS_GERER, ALERTES_CONSULTER
            ),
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
