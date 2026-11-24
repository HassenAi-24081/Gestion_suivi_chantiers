package com.suivichantiers.repository;

import com.suivichantiers.model.RapportJournalier;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface RapportJournalierRepository extends JpaRepository<RapportJournalier, Long> {
    List<RapportJournalier> findByChantier_IdOrderByDateDesc(Long chantierId);
    Optional<RapportJournalier> findByIdClientSync(String idClientSync);
}
