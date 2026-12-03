# Portefeuille électronique

Application mobile de portefeuille électronique : **Flutter** (mobile) + **Django / Django REST Framework** (API REST/JSON, JWT) + **PostgreSQL**, documentée avec **Swagger (OpenAPI)**, conteneurisée avec **Docker**.
Projet du Groupe 350 · GIT/GLO4 · encadrant : Mr TADIE AYMRIC.

```
portefeuille-electronique/
├── backend/        API Django (apps : core, accounts, wallet, notifications, audit, adminapi)
├── mobile/         Application Flutter (Riverpod, go_router, dio)
├── docs/           API.md (contrat d'API), ARCHITECTURE.md (règles métier → code)
├── postman/        Collection + environnement Postman
├── docker-compose.yml   PostgreSQL + backend + pgAdmin
└── .env.example
```

## Démarrage rapide

### 1. Backend + base de données (Docker)
```bash
cp .env.example .env
docker compose up --build
```
- API : http://localhost:8000/api/v1/ · Swagger : http://localhost:8000/api/docs/ · Admin Django : http://localhost:8000/django-admin/ · pgAdmin : http://localhost:5050
- Au premier lancement, les migrations sont générées puis appliquées (`AUTO_MAKEMIGRATIONS=1`). **Committez ensuite les fichiers `apps/*/migrations/0001_initial.py`** générés dans `backend/`, puis mettez `AUTO_MAKEMIGRATIONS=0`.
- Avec `SEED_DEMO=1`, des comptes de démonstration sont créés : `aicha@portefeuille.example`, `carine@portefeuille.example`, `brice@portefeuille.example` et l'administrateur `admin@portefeuille.example`. Mot de passe `Demo@2026`, PIN `1234`.

### 2. Application mobile
```bash
cd mobile
flutter create . --org com.groupe350 --project-name portefeuille_electronique --platforms android,ios   # une seule fois
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1     # émulateur Android
```
Appareil réel : utilisez l'IP de votre PC (`http://192.168.x.x:8000/api/v1`). Voir `mobile/README.md` (permission INTERNET, trafic http en développement).

### 3. Sans Docker (backend seul)
```bash
cd backend
python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt
export USE_SQLITE=1                       # test rapide ; PostgreSQL pour la vraie configuration
python manage.py makemigrations && python manage.py migrate && python manage.py seed_demo
python manage.py runserver
```

## Tests
```bash
cd backend && python manage.py test          # règles de gestion RG1 à RG12 (PostgreSQL requis pour le test de concurrence)
cd mobile  && flutter test
```
Postman : importez `postman/*.json`, lancez d'abord « 4. Connexion » (compte démo) ; les jetons sont stockés automatiquement.

## Périmètre
Conforme au cahier des charges (BF1 à BF11). Hors périmètre (§6.2) : paiement de factures, crédit téléphonique, intégration réelle d'opérateurs, international. Les maquettes/prototype contiennent des écrans supplémentaires (QR, factures, épargne, budget…) qui ne sont **pas** implémentés ici.
Aucun SMS réel n'est envoyé : le code de vérification est journalisé (et renvoyé dans la réponse si `EXPOSE_DEBUG_CODE=1`).

## Statut de vérification
Le code a été écrit sans pouvoir exécuter Django ni Flutter (environnement hors ligne). Il est relu et passe la compilation Python, mais **les migrations, les tests et la compilation Flutter restent à lancer** (voir commandes ci-dessus) ; corrigez ou signalez les erreurs éventuelles.
