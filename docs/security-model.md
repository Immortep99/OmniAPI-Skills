# Security model

This describes security at two layers: (1) this repository's own hygiene, and (2) what the skills instruct agents to enforce in the applications they integrate. For the second layer's full detail see [`skills/omniapi-integrator/references/security-checklist.md`](../skills/omniapi-integrator/references/security-checklist.md) (build-time) and [`skills/omniapi-security-review/references/review-checklist.md`](../skills/omniapi-security-review/references/review-checklist.md) (audit-time).

## This repository

- No real secrets are ever committed — only `.env.example` placeholders. Enforced by a secret scan in CI ([`.github/workflows/security.yml`](../.github/workflows/security.yml)) and by [SECURITY.md](../SECURITY.md).
- No production credentials or live OmniAPI instance are used in tests or scripts — `scripts/register-app.sh` and `skills/*/scripts/*.sh` all take a target instance/path as input rather than embedding one.
- Dependency surface is intentionally near-zero (no `package.json`/`requirements.txt` at the repo root) — the validation/packaging scripts use only the Python standard library plus PyYAML, keeping the audit surface small.

## What the skills enforce in target applications

The unifying principle across all three skills: **OmniAPI's own contract is the source of truth, re-derived from its source, never invented** — a fabricated endpoint, field, or auth flow is a worse outcome than a slower integration.

- **Secrets**: `X-Admin-Key` and per-app `X-API-Key` are server-side only; never shipped to a browser bundle or mobile binary. `JWT_SECRET` never leaves OmniAPI itself and should never be referenced by an integrating app.
- **Tokens**: platform-appropriate secure storage (OS keychain/keystore for native apps; server-side session over client `localStorage` where a backend exists); explicit acknowledgement of tradeoffs where no better option exists, rather than silent insecure defaults.
- **Authorization**: every write path re-checks ownership/role server-side; the client-controlled "hidden button" is never treated as an access control.
- **Error handling**: OmniAPI's `{ error, ... }` responses are mapped to the target app's own error types, never forwarded raw to end users.
- **Resilience**: timeouts on every call; retries only for idempotent/read-safe operations; rate-limit (429) responses are surfaced or backed off, never retried in a tight loop.
- **Logging**: credentials, tokens, and one-time codes are never logged, at any log level.
- **Tests**: an integration isn't done until there's a test proving an unauthorized request is actually rejected — not just that a valid one succeeds — and none of it runs against a production OmniAPI instance.

## Review, not just build-time, enforcement

`omniapi-security-review` exists specifically because build-time guidance can be skipped or drift over time. It's read-only by default (see its `SKILL.md`) — findings are reported with severity and a concrete exploit scenario, and code is only changed if explicitly asked, so a review can never silently mask what it found.

## Known limitations

- OmniAPI has no OpenAPI spec, so the contract reference here is hand-maintained; `omniapi-contract-sync` mitigates drift but doesn't eliminate the need to re-run it after upstream changes.
- These skills can't verify a *deployed* OmniAPI instance's actual configuration (e.g. whether `JWT_SECRET` is really set in production) — they can only tell an agent to ask/check, not confirm it from here.
- The secret-scan/leak-detection scripts (`scan-for-leaks.sh`, CI secret scanning) are pattern-based and will miss cleverly obfuscated or split secrets — treat clean output as "nothing obvious found," not a guarantee.
