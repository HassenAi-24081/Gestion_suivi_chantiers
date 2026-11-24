package com.suivichantiers.repository;

import com.suivichantiers.model.Entreprise;
import com.suivichantiers.model.enums.StatutValidationEntreprise;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface EntrepriseRepository extends JpaRepository<Entreprise, Long> {
    List<Entreprise> findByStatutValidation(StatutValidationEntreprise statut);
}
