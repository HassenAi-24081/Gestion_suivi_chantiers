# Backend — Suivi des Chantiers (à venir)

Ce dossier contient le squelette Maven de l'API métier **Spring Boot**. Les
**entités JPA sont implémentées** (`model/`) et alignées champ à champ sur le
modèle de données du document de conception (§9.1) et sur les modèles Dart
correspondants (`frontend/lib/models/`). Les couches repository/service/
controller restent à développer.

## Stack

| Composant | Technologie |
|---|---|
| API métier | Spring Boot 3.3 / Java 21 |
| Base de données | PostgreSQL |
| Authentification | JWT (jjwt) avec refresh token |
| Stockage fichiers (photos) | Firebase Storage |
| Notifications push | Firebase Cloud Messaging |

## Arborescence actuelle

```
backend/
  pom.xml
  src/main/
    java/com/suivichantiers/
      SuiviChantiersApplication.java
      model/
        Role.java
        Utilisateur.java
        Chantier.java
        Tache.java
        RapportJournalier.java
        Photo.java
        Depense.java
        Alerte.java
        enums/
          RoleType.java
          ChantierStatut.java
          TacheStatut.java
          TachePriorite.java
          StatutSynchronisation.java
          StatutValidationRapport.java
          StatutDepense.java
          TypeAlerte.java
      # à créer : config/ · controller/ · service/ · repository/ · dto/ · security/
    resources/
      application.yml
```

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
  n'est jamais sérialisé dans les réponses API, conformément à §13.3.
- Les dépendances entre tâches et l'affectation multi-chantiers des
  utilisateurs sont modélisées comme des relations `@ManyToMany`, cohérentes
  avec les relations N,N décrites en §9.2 du document de conception.

## Prochaines étapes

1. `mvn spring-boot:run` une fois une base PostgreSQL locale configurée
   (voir `application.yml` pour les variables d'environnement attendues).
2. Créer les `Repository` Spring Data JPA (un par entité).
3. Créer `ChantierService` portant les calculs d'agrégats et règles de
   gestion décrits ci-dessus (miroir de `frontend/lib/logic/regles_metier.dart`).
4. Exposer les endpoints REST consommés par `frontend/lib/data/mock_data.dart`
   (ce fichier sert de contrat temporaire — chaque méthode `MockData.xxx`
   devra être remplacée par un appel HTTP au service correspondant).
5. Implémenter `security/` (filtre JWT, `UserDetailsService`, configuration
   Spring Security basée sur `RoleType`).
6. Mettre en place la file de synchronisation offline (endpoint de "batch
   upload" pour les rapports/photos créés hors ligne, en s'appuyant sur
   `RapportJournalier.idClientSync` pour la déduplication, §10.1).

