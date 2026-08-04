package com.suivichantiers.repository;

import com.suivichantiers.model.Photo;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface PhotoRepository extends JpaRepository<Photo, Long> {
    List<Photo> findByChantier_IdOrderByHorodatageDesc(Long chantierId);
    List<Photo> findByRapport_Id(Long rapportId);
}
