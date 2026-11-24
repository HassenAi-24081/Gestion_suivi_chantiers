package com.suivichantiers.exception;

/**
 * Levée lorsqu'une entité demandée (par id) n'existe pas en base.
 * Traduite en HTTP 404 par {@link GlobalExceptionHandler}.
 */
public class ResourceNotFoundException extends RuntimeException {

    public ResourceNotFoundException(String message) {
        super(message);
    }

    public static ResourceNotFoundException of(String entite, Object id) {
        return new ResourceNotFoundException(entite + " introuvable (id=" + id + ")");
    }
}
