# Architecture

```
Flutter (mobile)  ──HTTPS/JSON, JWT──▶  Django REST Framework  ──ORM──▶  PostgreSQL
  Riverpod · go_router · dio             apps.accounts / wallet /           transactions ACID,
  flutter_secure_storage                 notifications / audit / adminapi    verrouillage de lignes
```

## Backend (`backend/apps`)
| App | Rôle |
|---|---|
| `core` | Paramètres système (plafonds, frais, PIN, durées), erreurs `{code, detail}`, permissions, normalisation des identifiants |
| `accounts` | Utilisateur (identifiant unique, rôle, statut, PIN haché, verrouillage), codes de vérification, JWT, profil |
| `wallet` | Portefeuille, transactions, **services atomiques** (`services.py`) |
| `notifications` | Notifications de transaction et de sécurité |
| `audit` | Journal d'audit immuable |
| `adminapi` | Supervision, comptes, retraits, paramètres, audit (rôle admin) |

## Règles de gestion → code
| Règle | Implémentation |
|---|---|
| RG1 identifiant unique | `User.identifier` unique + normalisation (`core/identifiers.py`) |
| RG2 un portefeuille, solde ≥ 0 | `OneToOne` + contrainte `wallet_balance_non_negative` |
| RG3 compte non vérifié/bloqué | `IsActiveUser` (toutes les routes) |
| RG4 solde ≥ montant + frais | `wallet/services.py` (transfer, withdraw) |
| RG5 montant > 0, plafonds | `check_amount`, `_check_daily`, contrainte `tx_amount_positive` |
| RG6 pas d'auto-transfert, destinataire actif | `services.transfer` |
| RG7 verrouillage du PIN | `accounts/services.check_pin` (paramètres `pin_max_attempts`, `pin_lock_minutes`) |
| RG8 atomicité | `transaction.atomic()` dans `_execute` |
| RG9 pas de double débit | `select_for_update` (ordre fixe des verrous) + `Idempotency-Key` unique |
| RG10 référence unique, immuable | `Transaction.save/delete` ; correction par opération inverse (`reversal`) |
| RG11 frais avant confirmation | `GET transactions/quote` |
| RG12 aucun solde modifié sans opération | pas de route d'édition de solde ; admin Django en lecture seule |

## Sécurité
Mots de passe et PIN hachés (PBKDF2 Django), codes de vérification hachés, JWT court (15 min) + refresh avec rotation et liste noire, limitation de débit sur `auth/*`, HTTPS en production (`DJANGO_DEBUG=0`), journalisation des connexions, transactions et actions admin.

## Parcours d'authentification
`register → verify (code) → set-pin (active + jetons)` ; connexion : `login (mot de passe) → pin (PIN) → jetons`.
