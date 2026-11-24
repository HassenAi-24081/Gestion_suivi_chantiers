package com.suivichantiers.exception;

/** Levée pour les échecs d'authentification (identifiants invalides, email déjà utilisé...). */
public class AuthException extends RuntimeException {
    public AuthException(String message) {
        super(message);
    }
}
