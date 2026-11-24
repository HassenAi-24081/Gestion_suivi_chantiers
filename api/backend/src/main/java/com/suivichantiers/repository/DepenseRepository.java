package com.suivichantiers.repository;

import com.suivichantiers.model.Depense;
import com.suivichantiers.model.enums.StatutDepense;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface DepenseRepository extends JpaRepository<Depense, Long> {
    List<Depense> findByChantier_IdOrderByDateDesc(Long chantierId);
    List<Depense> findByChantier_IdAndStatut(Long chantierId, StatutDepense statut);
}
