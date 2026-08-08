package com.suivichantiers.repository;

import com.suivichantiers.model.DemandeEntreprise;
import com.suivichantiers.model.enums.StatutValidationEntreprise;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface DemandeEntrepriseRepository extends JpaRepository<DemandeEntreprise, Long> {
    List<DemandeEntreprise> findByStatutValidation(StatutValidationEntreprise statut);
}
