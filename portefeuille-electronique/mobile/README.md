# Portefeuille électronique : application mobile (Flutter)

Application mobile (Flutter 3.24+, Dart 3.5+) du portefeuille électronique : inscription avec code de
vérification, création du PIN, connexion (mot de passe puis PIN), solde, recharge, transfert, demande
de retrait, historique filtrable, notifications, profil/sécurité et reçu numérique.
L'espace administrateur n'est pas dans l'application mobile.

Contrat d'API respecté : `../docs/API.md`.

## 1. Générer les dossiers plateformes (une seule fois)

Les dossiers `android/` et `ios/` ne sont pas versionnés ici. Depuis `mobile/` :

```bash
flutter create . --org com.groupe350 --project-name portefeuille_electronique --platforms android,ios
flutter pub get
```

`flutter create .` conserve `lib/`, `test/` et `pubspec.yaml` existants.

### Réglages Android (développement, API en HTTP)

Dans `android/app/src/main/AndroidManifest.xml` :

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <application
        android:label="Portefeuille électronique"
        android:usesCleartextTraffic="true"
        ...>
```

`usesCleartextTraffic="true"` est réservé au développement (backend en `http://`). Ne pas le garder en production (HTTPS obligatoire).
`flutter_secure_storage` demande `minSdkVersion 23` (`android/app/build.gradle`).

### iOS (développement)

Pour un backend en HTTP, ajouter une exception App Transport Security dans `ios/Runner/Info.plist`
(développement uniquement).

## 2. Lancer

Le backend Django doit tourner (voir `../backend`). L'URL de base de l'API est lue depuis
`API_BASE_URL` (défaut : `http://10.0.2.2:8000/api/v1`, la machine hôte vue depuis l'émulateur Android).

```bash
# Émulateur Android (défaut)
flutter run

# Appareil réel ou simulateur iOS : IP/hôte de la machine qui exécute le backend
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
```

Tests : `flutter test` ; analyse : `flutter analyze`.

## 3. Comptes de démo (seedés par le backend)

| Identifiant | Mot de passe | PIN |
|---|---|---|
| aicha@portefeuille.example | `Demo@2026` | `1234` |
| carine@portefeuille.example | `Demo@2026` | `1234` |

Lors d'une inscription, si le backend est en `DEBUG`, le code de vérification (`debug_code`) est affiché
dans un bandeau « Mode développement » avec un bouton pour le remplir automatiquement.

## 4. Structure du code

```
lib/
  main.dart                  initialisation (dates fr_FR) + ProviderScope
  app.dart                   MaterialApp.router (thème, locale fr)
  core/
    config/app_config.dart   nom de l'app, API_BASE_URL, longueur du PIN
    theme/                   charte (couleurs, thème Manrope)
    router/app_router.dart   go_router + redirection selon l'état d'authentification
    network/                 api_client (Dio, Bearer, refresh sur 401), api_exception, paginated
    storage/token_storage    jetons access/refresh (flutter_secure_storage)
    utils/                   formatters (FCFA, dates), validators
    widgets/                 boutons, champs, pavé PIN, cartes, StatusChip, états, coque de navigation
  features/
    auth/                    data (repository) · domain (User, session) · presentation (connexion,
                             inscription, vérification, création du PIN, saisie du PIN, AuthController)
    wallet/                  accueil : carte solde (œil), actions rapides, 3 dernières opérations
    transactions/            modèle, repository, recharge / transfert / retrait, confirmation + PIN
                             (frais via /transactions/quote, Idempotency-Key), reçu, historique + filtres
    notifications/           liste paginée, lu / tout lu, compteur de non lues
    profile/                 infos, plafonds et frais, nom, mot de passe, PIN, déconnexion
test/                        formatters, ApiException, modèle Transaction, pavé PIN
```

## 5. Comportements clés

- **Authentification** : `AuthController` (Riverpod `Notifier`) ; le routeur redirige vers `/login` sans session
  et vers `/home` une fois connecté. Au démarrage, la session est restaurée depuis les jetons sécurisés.
- **Intercepteur Dio** : ajoute `Authorization: Bearer`, sur 401 appelle `auth/token/refresh` une seule fois
  (partagé entre requêtes concurrentes), rejoue la requête ; si le refresh est refusé, déconnexion.
- **Erreurs** : `ApiException` lit `{code, detail, errors, ...}` ; messages dédiés pour `pin_invalid`
  (tentatives restantes), `account_locked` (date de déblocage), `insufficient_funds`, `limit_exceeded`, etc.
- **Idempotence** : un UUID `Idempotency-Key` par tentative de confirmation, conservé après une erreur
  réseau / 5xx (aucun double débit), renouvelé après une erreur définitive (PIN erroné, etc.).
- **Reçu** : « Partager » envoie le texte du reçu ; « Télécharger » propose un fichier `.txt` via la feuille
  de partage. `TODO(pdf)` dans `receipt_page.dart` : générer un vrai PDF.
- **Polices** : Manrope via `google_fonts` (téléchargée au premier lancement). Pour un fonctionnement hors ligne,
  embarquer les fichiers de police dans `assets/` et les déclarer dans `pubspec.yaml`.
