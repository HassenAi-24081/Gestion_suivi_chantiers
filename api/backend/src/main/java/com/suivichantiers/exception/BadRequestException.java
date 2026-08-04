package com.suivichantiers.exception;

/**
 * Levée pour toute violation de règle métier ou d'entrée invalide qui ne
 * relève pas de la validation Bean Validation standard (ex. §12.5 : un
 * rapport signé est immuable). Traduite en HTTP 400.
 */
public class BadRequestException extends RuntimeException {
    public BadRequestException(String message) {
        super(message);
    }
}
