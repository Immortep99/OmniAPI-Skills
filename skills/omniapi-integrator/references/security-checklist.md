# Security checklist for the integrating application

These apply to the client/app side of the integration — OmniAPI's own server-side hardening (Argon2id, helmet, rate limiting, Zod validation) is already handled by OmniAPI itself and documented in its `docs/security.md` / `AGENTS.md`. Don't re-implement it; do make sure the integrating app doesn't undermine it.

## Secrets

- `X-Admin-Key` and any per-app `X-API-Key` are server-side secrets. Never embed them in a browser bundle, mobile app binary, or client-side JS — proxy admin/app-management calls through the target app's own backend if the target is a browser/mobile client.
- JWTs issued to end users are the one credential that *does* live on the client. Never let `ADMIN_KEY` or a per-app `X-API-Key` be treated the same way as a user's JWT.
- Add real variables only to `.env.example` with placeholder values; never commit a working key.

## Token storage on the client

- Browser apps: prefer the target's existing session mechanism. If the target is a pure SPA with no backend of its own, storing the JWT in memory + refreshing via a short-lived cookie-backed session is preferable to `localStorage`; if `localStorage` is genuinely the only option (fully static SPA, no backend), say so explicitly and note the XSS exposure rather than silently doing it.
- Mobile apps: use the platform keychain/keystore, not plaintext files or unencrypted shared preferences.
- CLIs/bots/backends: use the existing secret store or env vars already used for other credentials in that project; don't invent a new one.

## Error mapping

Map OmniAPI's `{ error, ... }` responses and status codes to the target app's own error types instead of surfacing them raw:

| OmniAPI status | Meaning | Suggested target-side treatment |
|---|---|---|
| 400 | validation failure | surface field-level message if OmniAPI provided one, else generic "invalid input" |
| 401 | missing/invalid/expired token, missing/invalid API key, 2FA pending | force re-auth; for `twofa` pending, route to the 2FA step, don't treat as a hard failure |
| 403 | account banned/suspended, insufficient role | show account-status message from `reason` field if present; don't retry |
| 404 | unknown route, unknown app slug, resource not found | check the app slug/base URL config before assuming a data-layer 404 |
| 429 | rate limited | backoff and retry only for read-safe calls; for register/login/reset, surface to the user rather than silently retrying |
| 5xx | OmniAPI internal error | retry with backoff only for idempotent GETs; never retry `register`/payment-like operations blindly |

Never forward OmniAPI's raw JSON error body to end users without going through the target app's own error presentation layer — treat it as an internal detail, same as any other upstream dependency.

## Network

- HTTPS only outside local development.
- Set a connect + response timeout on every call to OmniAPI; don't let a hung upstream hang the target app's request handler indefinitely.
- Don't build a "call this arbitrary OmniAPI path" passthrough endpoint in the target app driven by unvalidated user input — that's an SSRF/authorization bypass risk. Enumerate the specific OmniAPI endpoints the target app actually proxies.

## Logging

- Never log the JWT, `X-API-Key`, `X-Admin-Key`, password, TOTP code, or password-reset/email-verification token — not even at debug level.
- Do log enough to correlate a failed OmniAPI call with the originating request (request/correlation ID) without logging the payload.

## Tests

- Test against a local OmniAPI instance, a mocked HTTP layer, or fixtures — never a production instance.
- Cover at minimum: successful login, expired/invalid token, missing API key (if `per-app`), banned-account rejection, 429 handling, and that no credential appears in captured logs during a failing request.
