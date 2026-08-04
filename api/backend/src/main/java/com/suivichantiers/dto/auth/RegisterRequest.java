package com.suivichantiers.dto.auth;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RegisterRequest(
        @NotBlank String nom,
        String prenom,
        @NotBlank @Email String email,
        String telephone,
        @NotBlank @Size(min = 6, message = "Le mot de passe doit contenir au moins 6 caractères") String motDePasse,
        @NotBlank String role
) {
}
