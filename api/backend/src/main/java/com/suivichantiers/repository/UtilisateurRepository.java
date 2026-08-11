package com.suivichantiers.repository;

import com.suivichantiers.model.Utilisateur;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface UtilisateurRepository extends JpaRepository<Utilisateur, Long> {
    Optional<Utilisateur> findByEmail(String email);
    boolean existsByEmail(String email);

    /** Isolation multi-entreprise (§ EntrepriseGuard) : utilisateurs d'une entreprise donnée. */
    List<Utilisateur> findByEntreprise_Id(Long entrepriseId);
}
