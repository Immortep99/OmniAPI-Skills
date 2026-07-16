# Review checklist (auditor's view)

Mirrors `omniapi-integrator/references/security-checklist.md` category-for-category, phrased as things to look for going wrong rather than things to do right.

## Secrets

- [ ] Is `X-Admin-Key` or any per-app `X-API-Key` reachable from a browser bundle, mobile binary, or public repo (including test fixtures and `.env` files that aren't gitignored)?
- [ ] Are real keys committed anywhere in git history, not just the current tree (`git log -p` / a secret-scanning tool, not just a working-tree grep)?
- [ ] Does `.env.example` contain a placeholder, or did a real value get pasted in and never scrubbed?
- [ ] Is `JWT_SECRET` (an OmniAPI-side secret) ever referenced or handled by the *integrating* app? It shouldn't be — that's a sign of a boundary violation (e.g. someone verifying JWTs independently instead of calling `/auth/me`).

## Token storage

- [ ] Browser app: is the JWT in `localStorage`/`sessionStorage` without a documented, explicit acknowledgement of the XSS tradeoff? Is there a CSP / XSS mitigation in place at all?
- [ ] Mobile app: plaintext file, unencrypted shared preferences, or app-bundle config instead of Keychain/Keystore?
- [ ] Is the token ever logged, included in a crash report, or sent to client-side analytics/error-tracking (Sentry, etc.) unredacted?

## Authorization

- [ ] Does every write path check `requireAuth` server-side, or does the integrating app trust a client-supplied user ID?
- [ ] Ownership checks: can user A read/modify user B's data through a parameter the client controls (IDOR)? Check any KV key or resource ID that comes from client input.
- [ ] Is `X-Admin-Key` gated behind anything beyond "whoever has the env var" on the integrating app's side — i.e. is an internal admin UI itself unauthenticated in front of it?
- [ ] Role checks: does the integrating app duplicate role logic instead of relying on OmniAPI's own `requireRole`/account data, and if so, can the two get out of sync?

## Error handling

- [ ] Does the integrating app forward OmniAPI's raw error JSON straight to end users, potentially leaking internal path/route info?
- [ ] Are 500s and stack traces from the *integrating* app's own code (not OmniAPI's) exposed to clients?
- [ ] Is a `429` from OmniAPI retried blindly in a loop instead of backing off/surfacing to the user — could this amplify a rate-limit situation?

## Network

- [ ] HTTPS enforced for the OmniAPI base URL outside local dev?
- [ ] Is there a request timeout at all, or can a hung OmniAPI call hang the integrating app's request handler indefinitely?
- [ ] Any user-controlled input feeding into a URL the app fetches (SSRF risk) — e.g. a "custom webhook" or "avatar from URL" feature bolted on beside the OmniAPI integration?
- [ ] Any TLS verification disabled "temporarily" and never re-enabled?

## Logging

- [ ] Grep logs/log statements for password, token, `X-Admin-Key`, `X-API-Key`, TOTP code, or reset/verification token — even at debug/trace level.
- [ ] Are full request/response bodies logged for auth endpoints (these contain passwords/tokens in the request body)?

## Dependencies

- [ ] Any HTTP client or JWT-handling library with a known high/critical CVE per `npm audit` (or the target stack's equivalent)?
- [ ] Any dependency added solely for this integration that duplicates something the project already has?

## Tests

- [ ] Is there a test that asserts an unauthorized request (missing/invalid token, wrong API key, wrong role) is actually rejected — not just that a valid request succeeds?
- [ ] Do tests run against a mock/local instance, or does a test suite accidentally depend on a shared/production OmniAPI instance?
