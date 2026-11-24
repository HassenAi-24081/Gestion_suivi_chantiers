package com.suivichantiers.repository;

import com.suivichantiers.model.Chantier;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ChantierRepository extends JpaRepository<Chantier, Long> {
    List<Chantier> findByEquipe_Id(Long utilisateurId);

    /** Isolation multi-entreprise (§ EntrepriseGuard) : chantiers d'une entreprise donnée. */
    List<Chantier> findByEntreprise_Id(Long entrepriseId);
}
