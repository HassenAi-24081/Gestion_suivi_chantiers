# BuildTrack — Admin Dashboard

Application Next.js (App Router, TypeScript, Tailwind) pour la validation
des demandes d'inscription des entreprises côté Super Admin. Elle vit à côté
du dossier `api/` (le backend Spring Boot) dans le projet `suivi-chantiersv2`.

```
suivi-chantiersv2/
├── api/               # backend Spring Boot
├── admin_dashboard/   # ce projet
└── lib/, screens/...  # app mobile Flutter
```

## Fonctionnalités

- **Connexion** via `POST /api/auth/login` (mêmes identifiants qu'un compte
  `Utilisateur` avec le rôle `SUPER_ADMIN`).
- **File d'attente des entreprises** : liste, filtrable par statut
  (`EN_ATTENTE`, `VALIDEE`, `REJETEE`, Toutes), avec compteur par onglet.
- **Approuver** un dossier → `PUT /api/admin/entreprises/{id}/valider`.
- **Rejeter** un dossier avec motif obligatoire → `PUT /api/admin/entreprises/{id}/rejeter`.
- Lien direct vers le document justificatif déposé par l'entreprise.

Toutes les routes `/api/admin/entreprises/**` exigent l'autorité
`ENTREPRISES_VALIDER` côté backend (voir `AdminEntrepriseController`) ; le
jeton JWT obtenu à la connexion est envoyé dans l'en-tête `Authorization`
sur chaque appel.

## Démarrage

```bash
cd admin_dashboard
npm install
cp .env.local.example .env.local   # ajuster NEXT_PUBLIC_API_URL si besoin
npm run dev
```

L'app démarre sur http://localhost:3000. Par défaut elle appelle le backend
sur `http://localhost:8081/api` (voir `api/backend/src/main/resources/application.properties`).

## Pré-requis côté backend

- Le backend Spring Boot doit tourner (port 8081) et sa configuration CORS
  autorise déjà toutes les origines (`SecurityConfig#corsConfigurationSource`),
  donc aucune configuration supplémentaire n'est nécessaire côté API.
- Il faut au moins un compte `SUPER_ADMIN` existant en base pour se
  connecter (créé via script de seed / insertion directe, ou via
  `POST /api/admin/auth/register-super-admin` par un Super Admin déjà
  authentifié — voir `AdminAuthController`).

## Structure

```
admin_dashboard/
├── app/
│   ├── login/page.tsx        # écran de connexion
│   ├── dashboard/
│   │   ├── layout.tsx        # garde d'authentification + navbar
│   │   └── page.tsx          # file d'attente des entreprises
│   ├── layout.tsx            # AuthProvider global
│   └── page.tsx              # redirige vers /login ou /dashboard
├── components/                # EntrepriseCard, RejectModal, StatusTabs, StatusBadge, Navbar
└── lib/
    ├── api.ts                 # client HTTP vers le backend Spring Boot
    ├── auth.tsx                # contexte d'authentification (JWT en localStorage)
    └── types.ts                # types miroirs des DTOs backend
```

## Notes

- La session (jeton + utilisateur) est stockée dans `localStorage` sous la
  clé `buildtrack_admin_session`. Aucune donnée sensible côté serveur n'est
  requise pour ce prototype ; à durcir (cookies httpOnly, refresh token)
  avant un déploiement en production.
- Le design reprend l'identité BuildTrack (navy `#1E3A5F`, amber `#F59E0B`)
  utilisée dans l'app Flutter (`ui_kit.dart`).
