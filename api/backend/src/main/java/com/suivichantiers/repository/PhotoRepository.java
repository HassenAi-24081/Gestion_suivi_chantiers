package com.suivichantiers.repository;

import com.suivichantiers.model.Photo;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface PhotoRepository extends JpaRepository<Photo, Long> {
    List<Photo> findByChantier_IdOrderByHorodatageDesc(Long chantierId);
    List<Photo> findByRapport_Id(Long rapportId);
    Optional<Photo> findByIdClientSync(String idClientSync);
}
