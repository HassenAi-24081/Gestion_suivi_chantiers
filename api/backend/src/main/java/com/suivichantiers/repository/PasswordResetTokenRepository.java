package com.suivichantiers.repository;

import com.suivichantiers.model.PasswordResetToken;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface PasswordResetTokenRepository extends JpaRepository<PasswordResetToken, Long> {

    Optional<PasswordResetToken> findByTokenHash(String tokenHash);

    /**
     * Invalide tout jeton de réinitialisation déjà émis pour cet
     * utilisateur — appelé à chaque nouvelle demande « mot de passe
     * oublié » ou juste après qu'un jeton a servi, pour qu'il n'en
     * subsiste jamais plus d'un utilisable à la fois par utilisateur.
     */
    @Modifying
    @Query("update PasswordResetToken t set t.utilise = true where t.utilisateur.id = :utilisateurId and t.utilise = false")
    void invaliderTousPourUtilisateur(@Param("utilisateurId") Long utilisateurId);
}
