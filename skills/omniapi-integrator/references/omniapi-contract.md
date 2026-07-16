# OmniAPI contract (derived from source, not guessed)

Source: https://github.com/Immortep99/OmniApi — Express 4 + TypeScript + Prisma + PostgreSQL. No OpenAPI/Swagger spec exists in the repo and no MCP server is implemented; the contract below is derived directly from `src/app.ts`, `src/config.ts`, `src/middleware/auth.ts`, and `src/routes/*.ts`. **Re-verify against the actual clone before relying on this** — a deployed instance may be a modified fork, and this file will drift as the upstream repo changes.

## Two account models (`AUTH_MODE`)

- `global` (default): one OmniAPI account works across every app on the instance. No `X-API-Key` needed for auth; `appId` is always `null`.
- `per-app`: each app is registered first (`POST /api/apps`) and gets its own API key. The same email can have independent accounts per app. Auth requests must carry `X-API-Key`.

This is a deployment-time decision made by whoever runs the OmniAPI instance, not something the integrating app chooses per-request. Ask the user which mode their instance uses, or check `GET /` on the instance (it echoes `authMode`).

## Two routing styles

- Global: `/api/auth/...`, `/api/kv...` — app resolved (if `per-app`) via the `X-API-Key` header.
- Per-app path: `/<app-slug>/auth/...`, `/<app-slug>/kv/...` — app resolved via the URL slug; `X-API-Key` is required unless the instance set `APP_KEY_REQUIRED=false`. Reserved slugs that can't be used as an app slug: `api, health, apps, auth, admin, docs, kv, metrics, status, favicon.ico`.

Per-app data (KV entries) is always scoped to the app regardless of `AUTH_MODE`; only the *user* scope depends on `AUTH_MODE`.

## Endpoints

| Method | Path | Auth header | Notes |
|---|---|---|---|
| GET | `/health` | none | DB ping included |
| GET | `/` | none | Echoes `authMode` and endpoint map |
| POST | `.../auth/register` | (X-API-Key if per-app) | `{ email, password, username? }` |
| POST | `.../auth/login` | — | email or username + password → JWT |
| POST | `.../auth/request-login-code` | — | 6-digit code emailed |
| POST | `.../auth/login-with-code` | — | `{ email, code }`, passwordless |
| GET | `.../auth/me` | Bearer | current account |
| POST | `.../auth/verify-email` | — | `{ token }` |
| POST | `.../auth/request-password-reset` | — | `{ email }` |
| POST | `.../auth/reset-password` | — | `{ token, password }` |
| POST | `.../auth/2fa/setup\|enable\|disable\|verify` | Bearer (setup/enable/disable) | TOTP via otplib |
| POST | `.../auth/passkey/register-options\|register-verify\|login-options\|login-verify` | mixed | WebAuthn via @simplewebauthn/server |
| GET/PATCH | `.../auth/profile` | Bearer | name, birthday, username |
| POST/DELETE | `.../auth/profile/avatar` | Bearer | Gravatar or S3-compatible upload, 2MB body limit (100KB elsewhere) |
| POST | `/api/apps` | X-Admin-Key | `{ name, slug }` → `{ apiKey, ... }` |
| GET | `/api/apps` | X-Admin-Key | list apps |
| DELETE | `/api/apps/:id` | X-Admin-Key | deletes app + its users/data |
| GET/PATCH | `/api/admin/users[/:id]` | X-Admin-Key | role/ban/flags |
| GET/PUT | `/api/admin/settings` | X-Admin-Key | e.g. which login methods are enabled |
| GET | `/api/admin/audit` | X-Admin-Key | audit log |
| GET/PUT/DELETE | `/api/kv[/:key]` | Bearer | global namespace |
| GET/PUT/DELETE | `/<slug>/kv[/:key]` | X-API-Key | per-app namespace |

## Auth tokens

- JWT Bearer, default expiry `JWT_EXPIRES_IN` (7d). `tokenVersion` on the user record lets password reset / 2FA changes revoke all existing tokens.
- A 2FA-pending intermediate JWT (`twofa: true` claim) is explicitly rejected by `requireAuth` — the client must complete `/auth/2fa/verify` first.
- A token is bound to the app scope it was issued under; it will not authenticate under a different app's path/slug.
- Account status is checked live against the DB on every authenticated request (`ACTIVE` required) — banned/suspended users are rejected immediately, not just at token-issue time.

## Error shape

All errors are JSON: `{ "error": "<message>" }`, occasionally with an extra field (e.g. `{ "error": "Account is banned", "reason": "..." }` for account-status errors). 500s are always a generic `{ "error": "Internal server error" }` — never a stack trace. 404 for unknown routes/apps is `{ "error": "Not found" }` or a slug-specific message.

## Rate limiting

Three layers (all 15-minute windows, `express-rate-limit`, standard `RateLimit-*` headers):
- `GLOBAL_RATE_LIMIT_MAX` (default 300) — every route.
- `RATE_LIMIT_MAX` (default 50) — all `/auth/*` routes.
- `SENSITIVE_RATE_LIMIT_MAX` (default 10) — `register`, `request-login-code`, `request-password-reset` specifically (these hash passwords or send email).

Design retry/backoff on the client assuming a 429 with `{ error: "Too many requests — try again later" }` is possible on any auth call, especially registration and code requests.

## Environment variables the OmniAPI instance itself reads

| Variable | Purpose | Required |
|---|---|---|
| `PORT` | listen port | no (3000) |
| `DATABASE_URL` | Postgres connection | yes (Railway sets it) |
| `DATABASE_URL_<SLUG>` | dedicated DB for one app | no |
| `AUTH_MODE` | `global` \| `per-app` | no (`global`) |
| `JWT_SECRET` | JWT signing key | **yes in production** — without it, a random secret is generated per process start and all tokens invalidate on every restart/deploy |
| `JWT_EXPIRES_IN` | token lifetime | no (7d) |
| `ADMIN_KEY` | enables `/api/apps` + `/api/admin/*` | required to use those endpoints at all |
| `APP_BASE_URL` | public URL, used in email links | recommended |
| `PASSWORD_MIN_LENGTH` | floor enforced at 8 regardless | no |
| `USERNAME_BLOCKLIST` | comma-separated additions to the built-in blocklist | no |
| `APP_KEY_REQUIRED` | require `X-API-Key` on per-app slug paths | no (`true`) |
| `RATE_LIMIT_MAX`, `SENSITIVE_RATE_LIMIT_MAX`, `GLOBAL_RATE_LIMIT_MAX` | see above | no |
| `PASSKEY_USER_VERIFICATION` | `required` \| `preferred` | no |
| `RP_ID`, `RP_NAME`, `RP_ORIGIN` | WebAuthn relying-party identity | needed for passkeys |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM` | outbound email; unset = logged to console instead of sent | no |
| `MAIL_CONSOLE_FALLBACK` | must be `true` to allow logging mail bodies to console **in production** (`NODE_ENV=production` or `RAILWAY_ENVIRONMENT` set) — reset/login tokens are in those bodies, so this is off by default in prod | no |
| `AVATAR_MAX_KB` | max avatar upload size in KB | no (512) |
| `STORAGE_DRIVER` | `none` (default, avatars fall back to Gravatar) or `s3` | no |
| `S3_BUCKET`, `S3_REGION`, `S3_ENDPOINT`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `S3_FORCE_PATH_STYLE`, `S3_PUBLIC_URL` | S3-compatible storage config (AWS S3, R2, B2, MinIO); only read when `STORAGE_DRIVER=s3` | required together if using S3 storage |

These are variables **OmniAPI** consumes, not variables the *integrating* app necessarily needs — the integrating app only needs the base URL and whichever keys it authenticates with (`X-API-Key`, `X-Admin-Key`), never `JWT_SECRET` (that never leaves the OmniAPI instance).

## What OmniAPI does not (yet) have

No OpenAPI/Swagger document, no MCP server, no official client SDK. Do not generate a typed client from a fabricated spec — derive types by hand from the routes above (or from the actual route/Zod-schema source if you need field-level precision), and do not implement an MCP integration for OmniAPI since none exists upstream.
