package com.suivichantiers.repository;

import com.suivichantiers.model.Alerte;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface AlerteRepository extends JpaRepository<Alerte, Long> {
    List<Alerte> findByUtilisateur_IdOrderByDateDeclenchementDesc(Long utilisateurId);
    List<Alerte> findByUtilisateur_IdAndLueFalseOrderByDateDeclenchementDesc(Long utilisateurId);
    List<Alerte> findByChantier_IdOrderByDateDeclenchementDesc(Long chantierId);
}
