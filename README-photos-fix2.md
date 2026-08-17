# Retrait de l'onglet Avant/Après + erreur "Une erreur inattendue est survenue"

## Fichiers modifiés

- `lib/screens/galerie_photos_screen.dart`
- `api/backend/src/main/java/com/suivichantiers/mapper/DtoMapper.java`

## 1. Retrait du mode "Avant / Après"

Le toggle Galerie / Avant-Après, `_buildComparaison`, `_comparaisonCard` et
`_ModeButton` ont été supprimés. La galerie affiche toujours la grille.

Les clés de traduction `compareModeLabel`, `notEnoughPhotosToCompare`,
`beforeLabel`, `afterLabel`, `galleryModeLabel` restent définies dans les
`.arb`/`app_localizations_*.dart` mais ne sont plus référencées nulle
part — je les ai laissées en place plutôt que de toucher aux 6 fichiers
de traduction pour un nettoyage cosmétique ; dites-moi si vous voulez que
je les retire aussi.

## 2. L'erreur "Une erreur inattendue est survenue"

Ce message ne vient pas de Flutter : c'est le texte renvoyé tel quel par
`GlobalExceptionHandler#handleGeneric` côté backend (catch-all sur
`Exception.class` → HTTP 500), affiché par la galerie via
`e is ApiException ? e.message : ...`. Concrètement : `GET
/api/chantiers/{id}/photos` renvoie un 500 pour ce chantier précis.

En inspectant `DtoMapper.toDto(Photo)`, j'ai trouvé un point non
défensif : `p.getRapport().getId().toString()` suppose que chaque photo a
un rapport rattaché. La contrainte `rapport_id NOT NULL` empêche ce cas
en usage normal via l'API, donc ce n'est peut-être pas *la* cause exacte,
mais je l'ai corrigé par précaution (repli sur chaîne vide plutôt que de
planter toute la liste si jamais une ligne orpheline existe en base).

**Cette correction est une mesure défensive, pas une certitude** — sans
accès à votre backend/logs, je n'ai pas pu reproduire le 500 exact. Si
l'erreur persiste après ce correctif, le plus rapide serait de me coller
la stack trace affichée dans la console Spring Boot au moment où vous
ouvrez l'onglet Photos de ce chantier ("hh") : la ligne
`Caused by: ...` en bas de la trace pointera directement la cause.

## Étapes manuelles

Aucune migration. Le changement `DtoMapper.java` nécessite un rebuild/
redémarrage du backend Spring Boot pour prendre effet.
