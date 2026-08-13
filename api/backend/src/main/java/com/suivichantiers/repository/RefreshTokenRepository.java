package com.suivichantiers.repository;

import com.suivichantiers.model.RefreshToken;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface RefreshTokenRepository extends JpaRepository<RefreshToken, Long> {

    Optional<RefreshToken> findByTokenHash(String tokenHash);

    /**
     * Révoque en une fois toutes les sessions actives d'un utilisateur —
     * utilisé lors d'une réinitialisation de mot de passe (§ AuthService),
     * pour qu'un jeton de rafraîchissement émis avant le changement de mot
     * de passe ne survive pas à celui-ci.
     */
    @Modifying
    @Query("update RefreshToken r set r.revoque = true where r.utilisateur.id = :utilisateurId and r.revoque = false")
    void revoquerTousPourUtilisateur(@Param("utilisateurId") Long utilisateurId);
}
