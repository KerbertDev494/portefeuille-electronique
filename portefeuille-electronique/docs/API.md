# Contrat d'API REST : Portefeuille électronique

Base : `/api/v1/` · JSON · Authentification : `Authorization: Bearer <access JWT>` (sauf routes `auth/*`).
Swagger : `/api/docs/` · Schéma OpenAPI : `/api/schema/`.
Devise : XAF (FCFA). Les montants sont des **entiers** (FCFA, sans décimales) dans les requêtes et des chaînes décimales dans les réponses (`"125500.00"`).

## Format des erreurs
Toujours : `{"code": "<slug>", "detail": "<message FR>", "errors": {champ: [messages]}?, ...extras}`
Codes : `validation_error`(400) `not_authenticated`(401) `permission_denied`(403) `not_found`(404) `pin_invalid`(400, extra `attempts_left`)
`account_locked`(423, extra `locked_until`) `account_not_active`(403) `code_invalid`(400) `code_expired`(400)
`insufficient_funds`(400) `limit_exceeded`(400, extra `limit`) `invalid_amount`(400) `self_transfer`(400) `recipient_not_found`(404)
`invalid_credentials`(401) `token_invalid`(400, jeton de l'étape PIN expiré/invalide) `idempotency_conflict`(409) `throttled`(429).

## Authentification (BF1 à BF3)
Parcours : inscription → code de vérification → création du PIN (active le compte) ; connexion = mot de passe puis PIN.

| Méthode | Route | Corps | Réponse |
|---|---|---|---|
| POST | `auth/register` | `{identifier, full_name, password}` | 201 `{identifier, expires_in, debug_code?}` (`debug_code` seulement si `DEBUG=True`) |
| POST | `auth/resend-code` | `{identifier}` | 200 `{expires_in, debug_code?}` |
| POST | `auth/verify` | `{identifier, code}` | 200 `{pin_token}` (jeton signé 15 min pour définir le PIN) |
| POST | `auth/set-pin` | `{pin_token, pin}` (4 chiffres) | 200 `{access, refresh, user}`, compte → actif |
| POST | `auth/login` | `{identifier, password}` | 200 `{pin_token}` (5 min) |
| POST | `auth/pin` | `{pin_token, pin}` | 200 `{access, refresh, user}` ; erreurs `pin_invalid`, `account_locked` |
| POST | `auth/token/refresh` | `{refresh}` | 200 `{access, refresh}` (rotation) |
| POST | `auth/logout` | `{refresh}` | 204 |

`identifier` : e-mail ou téléphone (`+237677123456`, ou 9 chiffres normalisés en +237).

## Profil et sécurité (BF10)
- `GET me` → `{id, identifier, full_name, role, status, created_at}`
- `PATCH me` `{full_name}` → user
- `POST me/change-password` `{old_password, new_password}` → 204
- `POST me/change-pin` `{old_pin, new_pin}` → 204
- `GET me/limits` → `{per_transaction, per_day, used_today, max_balance, fees:{transfer, withdrawal, recharge}}`; `fees.transfer` and `fees.withdrawal` are base FCFA rates per 1,000 FCFA, before the 2% discount. `fees.recharge` remains a fixed amount.

## Portefeuille (BF4)
- `GET wallet` → `{balance, currency:"XAF", updated_at}`

## Transactions (BF5 à BF8)
Toutes les routes qui déplacent de l'argent exigent le **PIN** dans le corps et l'en-tête **`Idempotency-Key: <uuid>`** (une même clé rejouée renvoie la même transaction, jamais un double débit).
- `GET transactions/quote?type=transfer|withdrawal|recharge&amount=5000` → `{amount, fee, total}` (frais visibles avant confirmation, RG11). Transfert et retrait utilisent le tarif administrable par 1 000 FCFA, réduit de 2 %, arrondi au FCFA le plus proche (minimum 1 FCFA).
- `POST transactions/recharge` `{amount, method: "orange_money"|"mtn_momo"|"card", pin}` → 201 transaction
- `POST transactions/transfer` `{recipient, amount, pin}` → 201 transaction
- `POST transactions/withdraw` `{amount, method: "orange_money"|"mtn_momo", phone, pin}` → 201 transaction (statut `pending` jusqu'à traitement par l'administrateur)
- `GET transactions?type=&status=&date_from=YYYY-MM-DD&date_to=&page=` → `{count, next, previous, results:[transaction]}`
- `GET transactions/{id}` et `GET transactions/{id}/receipt` → reçu numérique (même objet transaction)

Objet **transaction** :
```json
{"id":"uuid","reference":"PE-261128-004821","type":"recharge|transfer|withdrawal|reversal",
 "direction":"in|out","amount":"20000.00","fee":"250.00","status":"pending|success|failed",
 "created_at":"2026-11-28T09:12:00Z","network":"Portefeuille (interne)|Orange Money|MTN Mobile Money|Carte",
 "sender":{"name":"Aïcha Mbarga","identifier":"+237677123456"},
 "beneficiary":{"name":"Carine Eyenga","identifier":"+237650112233"},
 "counterpart_name":"Carine Eyenga"}
```
`direction` est relative à l'utilisateur connecté. `sender`/`beneficiary` peuvent contenir `{"name":"Mobile Money Orange","identifier":"+237..."}` pour recharge/retrait.

## Notifications (BF9)
- `GET notifications?page=` → pagination `{id, kind:"transaction|security", message, transaction (uuid|null), is_read, created_at}`
- `GET notifications/unread-count` → `{count}`
- `POST notifications/{id}/read` → 204 · `POST notifications/read-all` → 204

## Administration (BF11, rôle `admin` uniquement)
- `GET admin/stats` → `{operations_today, volume_today, active_accounts, pending_operations}`
- `GET admin/users?status=&q=&page=` → `{id, identifier, full_name, status, balance, created_at}` · `POST admin/users/{id}/block` · `POST admin/users/{id}/unblock` → user
- `GET admin/transactions?type=&status=&q=&page=` · `POST admin/transactions/{id}/approve` · `POST admin/transactions/{id}/reject` (rejet = remboursement par opération inverse tracée, RG10/RG12)
- `GET admin/settings` → `[{name, value, description}]` · `PUT admin/settings` `{name: value, ...}`
- `GET admin/audit-logs?action=&q=&page=` → `{id, actor, action, object_type, object_id, details, created_at}`
Aucune route ne permet de modifier un solde directement (RG12).
