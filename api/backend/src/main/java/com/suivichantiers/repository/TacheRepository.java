package com.suivichantiers.repository;

import com.suivichantiers.model.Tache;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TacheRepository extends JpaRepository<Tache, Long> {
    List<Tache> findByChantier_IdOrderByDateDebutAsc(Long chantierId);
    List<Tache> findByResponsable_Id(Long utilisateurId);
}
