# Modifications — Conducteur de travaux + refonte Planning

Ce zip contient uniquement les fichiers modifiés/ajoutés, avec leur chemin
d'origine dans le projet. À copier-coller par-dessus vos fichiers actuels.

## ⚠️ Fichier à supprimer manuellement

`lib/widgets/gantt_chart.dart` n'est plus utilisé (remplacé par le nouveau
Planning) et n'est plus référencé nulle part. Supprimez-le vous-même, il
n'est pas inclus dans ce zip (zip n'exprime pas les suppressions).

## 1. Conducteur de travaux

**Backend**
- `Chantier.java` : nouveau champ obligatoire `conducteur` (FK vers
  `utilisateurs`, colonne `conducteur_id`, `NOT NULL`).
- `ChantierRequest.java` / `ChantierDto.java` : `conducteurId` (+
  `conducteurNom` côté DTO pour l'affichage).
- `ChantierService.java` :
  - `resoudreConducteur()` valide que l'utilisateur choisi a bien le rôle
    `CONDUCTEUR` et appartient à la même entreprise que le chantier.
  - `listerTous()` filtre désormais les chantiers pour ne renvoyer que
    ceux attribués à l'appelant quand son rôle est `CONDUCTEUR`.
  - `trouverEntiteVerifiee()` applique la même règle sur l'accès par id
    (404 si le chantier ne lui est pas attribué), même logique que
    l'isolation multi-entreprise déjà en place.
- `V5__chantiers_conducteur_id.sql` : script de référence pour la prod
  (ddl-auto=update ajoute déjà la colonne en dev, mais ne migre pas les
  données existantes — voir le script pour la rétro-déduction depuis
  l'équipe existante).

**⚠️ Point d'attention** : `ChantierRequest.conducteurId` est désormais
obligatoire (`@NotBlank`). Toute création/mise à jour de chantier (y
compris depuis un futur écran "modifier chantier" ou l'admin web) devra
fournir ce champ, sous peine de 400.

**Flutter**
- `chantier.dart` : `conducteurId` (envoyé en requête) et `conducteurNom`
  (reçu, affichage seul).
- `creer_chantier_screen.dart` : nouveau champ obligatoire — liste
  déroulante des utilisateurs de rôle Conducteur de travaux (chargée via
  `ApiService.fetchEquipe()`, filtrée côté client), avec gestion des états
  chargement/erreur/liste vide.
- `chantier_detail_screen.dart` : le nom du conducteur est affiché dans
  l'en-tête du détail chantier (icône 👷, sous les dates).

Rappel : seuls `ADMIN_ENTREPRISE` et `SUPER_ADMIN` ont la permission
`CHANTIERS_GERER`, donc l'écran de création reste inaccessible aux
conducteurs eux-mêmes — pas de changement nécessaire côté permissions.

## 2. Refonte de l'onglet Planning

L'ancien Gantt tactile (pinch-to-zoom) est entièrement remplacé par une
vue plus simple :
- % d'avancement du projet (calcul serveur `avancementReel`, §12.1 — même
  source que le badge de santé, repli sur une moyenne locale des tâches
  si les indicateurs n'ont pas pu être chargés).
- Nombre de jours restants avant la date de fin (ou "délai dépassé" si la
  date est passée).
- Si la durée restante dépasse ~2 mois (60 jours), une estimation en mois
  restants est affichée en plus.
- Liste des tâches du chantier, chacune avec un badge d'état (à
  faire/en cours/terminée) et une barre de progression.

`_PlanningTab` reçoit maintenant `chantier` et `indicateurs` directement
du parent (`ChantierDetailScreen`, déjà chargés) plutôt que de refaire un
appel réseau redondant. Il ne récupère plus que les tâches.

## Localisation (fr/en/ar)

Nouvelles clés ajoutées dans `app_localizations.dart` (classe abstraite),
les 3 implémentations concrètes, et les 3 fichiers `.arb` source :

- `conducteurLabel`, `conducteurRequired`, `selectConducteurPlaceholder`,
  `noConducteurAvailable`
- `planningProgressLabel`, `planningDaysRemainingLabel`,
  `planningMonthsRemainingLabel`, `planningOverdueLabel`,
  `planningTasksListLabel`, `planningNoTasks`

## Non testé automatiquement

Le bac à sable ne dispose ni de Flutter ni de Maven (réseau restreint,
pas d'accès à pub.dev / Maven Central) : la vérification a été faite
manuellement (relecture, équilibrage accolades/parenthèses, validation
JSON des `.arb`). Un `flutter analyze` et un `mvn compile` restent
recommandés avant commit.
