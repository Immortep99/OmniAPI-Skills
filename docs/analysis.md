# Analysis

Written before any skill implementation, per the repository's working rule: analyze both repositories fully before generating files. This document is the source-of-truth trail for *why* the skills are shaped the way they are — re-run this analysis whenever OmniAPI's source changes meaningfully, since the skill reference files (`skills/*/references/*.md`) are snapshots derived from it, not live queries.

## 1. Recognized OmniAPI contract

Source analyzed: [`Immortep99/OmniApi`](https://github.com/Immortep99/OmniApi), specifically `src/app.ts`, `src/config.ts`, `src/middleware/auth.ts`, `src/routes/*.ts`, `AGENTS.md`, and `docs/*.md`. No OpenAPI/Swagger document and no MCP server exist in the repo — the contract below was derived directly from the Express route/middleware source, not from a spec.

- **Stack**: Express 4 + TypeScript + Prisma + PostgreSQL, deployed as a single Railway service.
- **Account model** is an operator-time choice (`AUTH_MODE=global|per-app`), not a per-request choice — this is the single biggest fork in how an integrating app must behave (SSO-style shared accounts vs. isolated per-app accounts with `X-API-Key`).
- **Auth surface**: password login, email-code passwordless login, TOTP 2FA, WebAuthn passkeys, JWT bearer tokens with `tokenVersion`-based revocation and live account-status checks on every request.
- **Data surface**: a per-app (and global) key-value store; anything beyond that requires the target app to add its own Prisma model + migration + router inside OmniAPI itself (see `examples/` in that repo), which is a different kind of change (modifying OmniAPI) than integrating a client against it.
- **Admin surface**: app registration/deletion, user/role/ban management, instance settings, audit log — all gated by a single `X-Admin-Key`, not a role-based admin JWT.
- **Cross-cutting**: three-tier rate limiting, Helmet security headers, Argon2id hashing, Zod validation, generic error bodies (`{ "error": "..." }`) with no stack traces ever exposed to clients.

Full endpoint/env-var/error-shape tables live in [`skills/omniapi-integrator/references/omniapi-contract.md`](../skills/omniapi-integrator/references/omniapi-contract.md) — this analysis file intentionally doesn't duplicate that table so it can't silently drift out of sync with it.

## 2. Recognized stack of the target application

There isn't one. This repository doesn't ship skills for a single target app — it ships skills that *a target app's own repository* invokes, for whatever stack that app happens to be. Each skill run re-analyzes the actual target at invocation time (`skills/omniapi-integrator/SKILL.md`, phase 1) rather than assuming a fixed stack here. What we *can* fix at authoring time is per-stack guidance for the common cases, which is why `skills/omniapi-integrator/references/stack-guides/` exists (Node/TypeScript covered explicitly, since that's OmniAPI's own stack and the most common fit; everything else routed through `generic-rest.md`).

## 3. Existing integration points

None. This is a greenfield skills repository — no reference target application or sample integration code exists here to build on or migrate away from. (OmniAPI's own `examples/` directory is a template for *extending OmniAPI itself* with a new data model, which is a distinct concern from a client integrating against it, and is out of scope for these skills.)

## 4. Risks and conflicts

- **No OpenAPI spec** means the contract reference is hand-maintained and can drift from the real source silently. Mitigated by making drift-detection an explicit skill ([`omniapi-contract-sync`](../skills/omniapi-contract-sync/SKILL.md)) rather than a one-time doc.
- **`JWT_SECRET` fallback**: if unset, OmniAPI generates a random secret per process start, invalidating all sessions on every restart/deploy. This is an OmniAPI-operator risk, not something an integrating client can work around — the skills must surface it as a required manual step, not silently assume it's set.
- **`AUTH_MODE` is a one-way-ish decision**: switching `global` → `per-app` orphans existing users (`appId` becomes unreachable via app keys). Skills must ask which mode is in use rather than assuming, and must warn before recommending a switch.
- **No MCP support upstream**: several ecosystems now default to "wire everything through MCP." Inventing an MCP connector for OmniAPI would mean fabricating tools that don't exist server-side. Decision recorded below: no MCP skill is created; the integrator skill documents this as an explicit non-goal instead.
- **Admin key is a single flat secret** (no scoping/rotation built into OmniAPI beyond replacing the env var) — the security-review skill needs to check that it's never pushed to a client bundle, since OmniAPI itself has no way to detect that misuse.

## 5. Recommended integration strategy

REST-first, single encapsulated integration layer per target app (`client/config/auth/errors/types/services`), reusing whatever HTTP client, DI, config, and logging conventions already exist in the target — never a parallel system. Treat the contract reference as a hypothesis to re-verify against the live source on every run, not a cached fact. Do not attempt typed-client *generation* from a spec (none exists); hand-maintain types for only the endpoints actually used, and keep that in sync explicitly via the contract-sync skill rather than assuming it stays correct.

## 6 & 7. Skill architecture decision and reasoning

Three skills, not one and not more:

| Skill | Responsibility | Why separate |
|---|---|---|
| [`omniapi-integrator`](../skills/omniapi-integrator/SKILL.md) | Analyze a target app + OmniAPI, plan, implement, and test a new (or extended) integration. | The default entry point; most requests ("add login backed by OmniAPI") fit entirely inside one compact workflow, so this stays a single skill rather than being split into "plan" vs. "implement" sub-skills — splitting that further would just add hand-off overhead for the common case. |
| [`omniapi-contract-sync`](../skills/omniapi-contract-sync/SKILL.md) | Re-derive the contract from OmniAPI's actual source and reconcile it against `omniapi-integrator/references/omniapi-contract.md` and any hand-written client types in the target app. | Distinct trigger (OmniAPI changed, or "is our client still accurate?") and distinct output (a diff/update, not a new integration) from the integrator's job. Bundling it into the integrator would make that skill re-run a full source diff on every unrelated integration task. |
| [`omniapi-security-review`](../skills/omniapi-security-review/SKILL.md) | Audit an *existing* integration (secrets handling, token storage, error mapping, rate-limit/retry behavior) without changing or building anything. | A review has a different failure mode than implementation — it must not silently "fix" things — so keeping it as a separate, explicitly non-mutating skill avoids a build-skill quietly turning into an audit-and-rewrite skill. |

**Not created**: an `omniapi-mcp-connector` skill. OmniAPI has no MCP server today, so a connector skill would have nothing real to connect to — it would either fabricate MCP tools (violates the "never invent endpoints/tools" rule) or ship as an empty shell. `omniapi-integrator/SKILL.md` documents this as a non-goal directly (§0/§3 of that file) so agents don't try to build one; if OmniAPI adds MCP support upstream, add the skill then, grounded in what actually exists.
