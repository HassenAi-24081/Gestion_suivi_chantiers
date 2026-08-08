package com.suivichantiers.config;

import com.suivichantiers.model.Role;
import com.suivichantiers.model.Utilisateur;
import com.suivichantiers.model.enums.RoleType;
import com.suivichantiers.repository.RoleRepository;
import com.suivichantiers.repository.UtilisateurRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

/**
 * Crée au démarrage le tout premier compte Super Admin si aucun n'existe
 * encore en base, puisque AdminAuthController#inscrireSuperAdmin exige
 * déjà un Super Admin authentifié pour en créer un nouveau (voir sa
 * Javadoc : "Le tout premier compte doit être créé hors API").
 *
 * S'exécute après RolePermissionInitializer (qui crée le rôle SUPER_ADMIN
 * et ses permissions) grâce à @Order.
 *
 * Identifiants par défaut — à changer après la première connexion, et à
 * retirer ou surcharger via variables d'environnement avant un déploiement
 * en production.
 */
@Component
@Order(2)
public class SuperAdminSeeder implements CommandLineRunner {

    private static final String EMAIL_DEFAUT = "24081@supnum.mr";
    private static final String MOT_DE_PASSE_DEFAUT = "12345678";

    private final UtilisateurRepository utilisateurRepository;
    private final RoleRepository roleRepository;
    private final PasswordEncoder passwordEncoder;

    public SuperAdminSeeder(
            UtilisateurRepository utilisateurRepository,
            RoleRepository roleRepository,
            PasswordEncoder passwordEncoder
    ) {
        this.utilisateurRepository = utilisateurRepository;
        this.roleRepository = roleRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    public void run(String... args) {
        if (utilisateurRepository.existsByEmail(EMAIL_DEFAUT)) {
            return;
        }

        Role superAdminRole = roleRepository.findByNom(RoleType.SUPER_ADMIN)
                .orElseThrow(() -> new IllegalStateException(
                        "Rôle SUPER_ADMIN introuvable — RolePermissionInitializer doit s'exécuter avant ce seeder."));

        Utilisateur superAdmin = new Utilisateur();
        superAdmin.setNom("Admin");
        superAdmin.setPrenom("Super");
        superAdmin.setEmail(EMAIL_DEFAUT);
        superAdmin.setMotDePasse(passwordEncoder.encode(MOT_DE_PASSE_DEFAUT));
        superAdmin.setRole(superAdminRole);
        superAdmin.setActif(true);
        // Pas d'entreprise : le Super Admin gère la plateforme au global (voir Utilisateur#entreprise).

        utilisateurRepository.save(superAdmin);
    }
}
