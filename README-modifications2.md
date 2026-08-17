# Modifications — Équipe (Team) : auto-affectation + conducteur + sélection à la création

Ce zip contient uniquement les fichiers modifiés, avec leur chemin d'origine
dans le projet. À copier-coller par-dessus vos fichiers actuels.

## 1. Auto-affectation à l'équipe quand une tâche est assignée

**Backend — `TacheService.java`**
- `appliquerRequest()` : quand une tâche reçoit un `responsable`, celui-ci
  est désormais ajouté automatiquement à `Chantier#equipe` s'il n'y était
  pas déjà (nouvelle méthode privée `ajouterAEquipeSiAbsent`).
- S'applique aussi bien à la création qu'à la modification d'une tâche
  (les deux passent par `appliquerRequest`).
- Idempotent (`Set.add()` ne déclenche un `save()` du chantier que si
  l'utilisateur n'y figurait pas déjà) — pas d'écriture redondante sur la
  table de jointure `chantier_affectation`.
- N'affecte jamais le conducteur (`Chantier#conducteur`), qui reste un
  champ à part.
- Comportement volontairement additif seulement : réaffecter une tâche à
  quelqu'un d'autre ne retire pas l'ancien responsable de l'équipe.

## 2. Le conducteur apparaît maintenant dans l'onglet Équipe

**Flutter — `chantier_detail_screen.dart`**
- `_EquipeTab` reçoit maintenant le `Chantier` déjà chargé par l'écran
  parent (évite un appel réseau supplémentaire).
- `_charger()` ajoute explicitement le conducteur du chantier en tête de
  liste s'il n'y figure pas déjà via `chantiersAssignes` — nécessaire
  car `Chantier#conducteur` est un champ séparé de `Chantier#equipe`
  côté backend (voir `README-modifications.md`, section 1).
- La tuile du conducteur est mise en valeur (bordure colorée + badge
  "Conducteur de travaux"/"Site supervisor"/"مدير الأشغال" selon la
  langue) pour le distinguer visuellement du reste de l'équipe.

## 3. Sélection de l'équipe (ingénieur / chef de chantier) à la création

**Flutter — `creer_chantier_screen.dart`**
- Le chargement des utilisateurs (`_chargerConducteurs` → renommé
  `_chargerEquipe`) alimente maintenant deux listes : les conducteurs
  (champ obligatoire, inchangé) et les candidats à l'équipe
  (`RoleUtilisateur.ingenieur` / `RoleUtilisateur.chefChantier`).
- Nouveau bloc de cases à cocher sous le sélecteur de conducteur,
  affiché uniquement s'il existe au moins un candidat.
- Les ID sélectionnés sont envoyés via le paramètre `equipeIds`, déjà
  supporté de bout en bout côté API/backend (`ChantierRequest.equipeIds`)
  mais jusqu'ici jamais renseigné par aucun écran.
- Champ optionnel : un chantier peut toujours être créé sans équipe
  d'emblée (les membres seront de toute façon rattachés automatiquement
  dès qu'on leur assigne une tâche — voir section 1).

## Non testé automatiquement

Même limitation que `README-modifications.md` : pas de Flutter ni de
Maven dans ce bac à sable. Vérification faite par relecture manuelle
(équilibrage accolades/parenthèses). Un `flutter analyze` et un
`mvn compile` restent recommandés avant commit.
