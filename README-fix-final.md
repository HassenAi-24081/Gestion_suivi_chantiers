# Vrai correctif : 500 sur GET /chantiers/{id}/photos

## Fichiers modifiés

- `api/backend/src/main/java/com/suivichantiers/mapper/DtoMapper.java`
- `api/backend/src/main/java/com/suivichantiers/exception/GlobalExceptionHandler.java`
  (retour au message générique — retrait du patch de diagnostic)

## Cause exacte (merci pour le log, il était limpide)

```
org.hibernate.LazyInitializationException: failed to lazily initialize
a collection of role: com.suivichantiers.model.Photo.annotations:
could not initialize proxy - no Session
```

`Photo.annotations` est un `@ElementCollection` chargé en LAZY.
`DtoMapper.toDto(Photo)` faisait :

```java
p.getAnnotations()  // passe la référence au proxy Hibernate tel quel
```

Avec `open-in-view: false` (application.yml), la session Hibernate se
ferme dès que `PhotoService.listerParChantier` retourne. Jackson essaie
ensuite de sérialiser la réponse JSON *après coup* — au moment où il
essaie de lire le contenu de `annotations`, la session n'existe plus.
D'où le 500 (`HttpMessageNotWritableException` → `LazyInitializationException`),
et uniquement pour les photos (aucune autre entité de `DtoMapper` n'avait
ce problème — `chantiersIds`/`deps` ailleurs dans le fichier étaient déjà
correctement matérialisées en `List` avant d'être posées sur le DTO).

## Correctif

```java
List.copyOf(p.getAnnotations())
```

Force le chargement de la collection tant que la transaction du service
appelant est encore active, puis en fait une vraie copie — Jackson n'a
alors plus besoin de la session Hibernate pour sérialiser.

## Étapes manuelles

Redémarrer le backend Spring Boot. Aucune migration, aucun changement
Flutter nécessaire — la galerie et le détail de rapport fonctionneront
tels quels une fois ce fichier déployé.
