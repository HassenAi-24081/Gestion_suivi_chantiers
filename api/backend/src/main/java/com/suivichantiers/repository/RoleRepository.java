package com.suivichantiers.repository;

import com.suivichantiers.model.Role;
import com.suivichantiers.model.enums.RoleType;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface RoleRepository extends JpaRepository<Role, Long> {
    Optional<Role> findByNom(RoleType nom);
}
