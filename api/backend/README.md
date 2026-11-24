# Backend — Suivi des Chantiers

API métier **Spring Boot 3.3 / Java 21**. Toutes les couches sont
implémentées : `model/` (JPA), `repository/`, `service/`, `controller/`,
`dto/`, `mapper/` et `exception/`.

**Aucune sécurité n'est en place** : l'API est entièrement ouverte, sans
authentification ni jeton. `/api/auth/register` et `/api/auth/login`
existent uniquement pour créer un utilisateur et retrouver son profil ; ils
ne renvoient pas de jeton et aucune route n'exige d'en-tête `Authorization`.
Les mots de passe sont stockés en clair. À ne jamais utiliser tel quel en
production.

## Stack

| Composant | Technologie |
|---|---|
| API métier | Spring Boot 3.3 / Java 21 |
| Base de données | PostgreSQL |
| Authentification | Aucune — API ouverte |
| Stockage fichiers (photos) | Firebase Storage |
| Notifications push | Firebase Cloud Messaging |

## Arborescence

```
backend/src/main/java/com/suivichantiers/
  SuiviChantiersApplication.java
  model/            entités JPA (inchangé)
  model/enums/
  repository/       Spring Data JPA — un par entité
  dto/               records de requête/réponse (contrat JSON = enums Dart lowerCamelCase)
  dto/auth/          LoginRequest, RegisterRequest, AuthResponse
  mapper/            DtoMapper — conversion Entité <-> DTO
  util/              EnumMapper — conversion enum Java <-> chaîne Dart
  service/           logique métier + règles de gestion §12
  controller/        endpoints REST
  exception/         ResourceNotFoundException, BadRequestException, AuthException, GlobalExceptionHandler
```

## Convention JSON

Le JSON échangé avec l'app Flutter suit exactement les enums Dart
(`frontend/lib/models/*.dart`), pas les enums Java : par ex. `RoleType.CHEF_CHANTIER`
est sérialisé `"chefChantier"`. Toute la conversion est centralisée dans
`util/EnumMapper.java`. Les identifiants numériques (`Long` côté JPA) sont
sérialisés en `String` pour matcher les modèles Dart (`id`, `chantierId`, ...).

## Endpoints

| Méthode | URL | Description |
|---|---|---|
| POST | `/api/auth/register` | Inscription — retourne le profil créé |
| POST | `/api/auth/login` | Connexion — retourne le profil |
| GET | `/api/utilisateurs` | Liste des utilisateurs |
| GET/PUT/DELETE | `/api/utilisateurs/{id}` | Détail / mise à jour / suppression |
| GET/POST | `/api/chantiers` | Liste / création |
| GET/PUT/DELETE | `/api/chantiers/{id}` | Détail / mise à jour / suppression |
| GET | `/api/chantiers/{id}/indicateurs` | Avancement réel/théorique, budget consommé, indicateur santé, courbes en S (§12.1-12.3) |
| GET/POST | `/api/chantiers/{chantierId}/taches`, `/api/taches` | Tâches d'un chantier / création |
| GET/PUT/DELETE | `/api/taches/{id}` | Détail / mise à jour / suppression |
| GET/POST | `/api/chantiers/{chantierId}/rapports`, `/api/rapports` | Rapports journaliers d'un chantier / création (dédupliqués par `idClientSync`, §10.1) |
| GET/PUT/DELETE | `/api/rapports/{id}` | Détail / mise à jour (refusée si signé, §12.5) / suppression |
| PATCH | `/api/rapports/{id}/validation` | Change le statut de validation (`{"statut": "valide"}`) |
| GET/POST | `/api/chantiers/{chantierId}/photos`, `/api/photos` | Photos d'un chantier / création |
| GET/PUT/DELETE | `/api/photos/{id}` | Détail / mise à jour / suppression |
| GET/POST | `/api/chantiers/{chantierId}/depenses`, `/api/depenses` | Dépenses d'un chantier / création |
| GET | `/api/chantiers/{chantierId}/depenses/repartition` | Répartition par catégorie (dépenses validées, §12.3) |
| GET/PUT/DELETE | `/api/depenses/{id}` | Détail / mise à jour / suppression |
| GET | `/api/utilisateurs/{id}/alertes?nonLues=true` | Alertes d'un utilisateur destinataire |
| GET | `/api/chantiers/{id}/alertes` | Alertes d'un chantier |
| POST | `/api/chantiers/{id}/alertes/generer` | Recalcule §12.2/12.3 et crée les alertes manquantes |
| PATCH | `/api/alertes/{id}/lue` | Marque une alerte comme lue |

## Modèle de données implémenté

| Entité | Champs | Relations |
|---|---|---|
| **Role** | id, nom (RoleType) | ← Utilisateur (N,1) |
| **Utilisateur** | id, nom, prénom, email, téléphone, mot_de_passe (haché), actif, date_creation | → Role (N,1) · ↔ Chantier (N,N via `chantier_affectation`) |
| **Chantier** | id, nom, description, adresse, latitude/longitude, date_debut, date_fin, budget, statut, seuil_alerte_budget, tolerance_retard | ↔ Utilisateur (N,N) · ← Tâche, Rapport, Dépense, Alerte (1,N) |
| **Tâche** | id, chantier_id, titre, description, date_debut, date_fin, avancement, statut, priorité, responsable_id | → Chantier (N,1) · → Utilisateur (N,1) · ↔ Tâche (dépendances, N,N via `tache_dependance`) |
| **RapportJournalier** | id, chantier_id, utilisateur_id, date, météo, effectif, incidents, observations, signature, signe, statut_synchronisation, statut_validation, avancement_du_jour, id_client_sync | → Chantier (N,1) · → Utilisateur (N,1) · ← Photo (1,N) |
| **Photo** | id, chantier_id, rapport_id, tache_id, url, latitude/longitude, horodatage, annotations | → RapportJournalier (N,1) · → Tâche (N,1, optionnel) |
| **Dépense** | id, chantier_id, utilisateur_id, catégorie, montant, date, justificatif, statut | → Chantier (N,1) · → Utilisateur (N,1) |
| **Alerte** | id, chantier_id, utilisateur_id, type, seuil, message, date_declenchement, statut_lu | → Chantier (N,1) · → Utilisateur (N,1, destinataire) |

Points importants :
- **`budgetRéalisé` et `avancementRéel/Théorique` du chantier ne sont pas des
  colonnes** — comme côté Dart (`regles_metier.dart`), ce sont des agrégats
  calculés à la volée par un futur `ChantierService`, à partir des Tâches et
  des Dépenses **validées** (règles §12.1-12.3). Persister ces valeurs
  créerait un risque de désynchronisation avec les données sources.
- Le mot de passe (`Utilisateur.motDePasse`) est annoté `@JsonIgnore` : il
  n'est jamais sérialisé dans les réponses API, mais il est stocké **en
  clair** côté base — l'API n'a aucune sécurité (voir avertissement en tête
  de fichier).
- Les dépendances entre tâches et l'affectation multi-chantiers des
  utilisateurs sont modélisées comme des relations `@ManyToMany`, cohérentes
  avec les relations N,N décrites en §9.2 du document de conception.

## Démarrer en local

1. Créer la base PostgreSQL (`buildtrack`, voir `application.properties`,
   qui prévaut sur `application.yml` pour les clés en doublon).
2. `mvn spring-boot:run` (le schéma est créé/mis à jour automatiquement,
   `ddl-auto=update`).
3. L'app Flutter cible `http://10.0.2.2:8081/api` en développement (émulateur
   Android) — voir `frontend/lib/data/mock_data.dart`.

## Prochaines étapes suggérées

- File de synchronisation batch pour les rapports/photos créés hors ligne.
- Relais FCM effectif pour les alertes générées par `AlerteService`.
- Upload direct des photos (actuellement seule l'URL déjà hébergée est acceptée).
- Réintroduire une authentification (JWT ou session) et hacher les mots de
  passe avant tout déploiement au-delà d'un usage local/démo.

