# Patch de diagnostic temporaire

## Fichier modifié

- `api/backend/src/main/java/com/suivichantiers/exception/GlobalExceptionHandler.java`

## Ce que ça fait

Le null-check ajouté dans `DtoMapper` n'a pas suffi — l'erreur persiste,
donc ce n'est pas (uniquement) ce point-là. Sans accès à votre console
backend, je ne peux pas voir la vraie exception qui déclenche le 500.

Ce patch fait en sorte que **le message d'erreur affiché dans l'app**
contienne directement le nom de la classe d'exception Java + son message,
au lieu du texte générique "Une erreur inattendue est survenue". Il logue
aussi la stack trace complète sur la sortie standard, si vous avez accès
aux logs par ailleurs.

## À faire

1. Redéployer/redémarrer le backend avec ce fichier.
2. Rouvrir l'onglet Photos du chantier "hh" (celui qui plante).
3. Le bandeau d'erreur affichera maintenant le vrai message, par ex.
   `NullPointerException: Cannot invoke "..."` ou
   `PropertyReferenceException: ...` etc.
4. Copiez-collez-moi ce texte exact — ça me donnera la ligne de code
   fautive directement, plutôt que de deviner.

## Important

**Ne pas garder ce patch en production** : exposer les détails
d'exception au client est une fuite d'information (chemins internes,
noms de classes, etc.). Une fois la cause identifiée et corrigée, remettre
le message générique — je vous fournirai la version finale propre à ce
moment-là.
