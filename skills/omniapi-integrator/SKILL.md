---
name: omniapi-integrator
description: Connects a new or existing application (web, mobile, desktop, CLI, backend, bot, or AI agent) to the OmniAPI backend (https://github.com/Immortep99/OmniApi) safely and idiomatically. Use when the user wants to add login/auth, key-value storage, per-app API-key routing, 2FA, passkeys, or file uploads backed by OmniAPI to their project, or wants an existing OmniAPI integration reviewed, extended, or migrated. Analyzes the target app's stack and conventions plus the actual OmniAPI source (routes, middleware, config) before writing any integration code — never invents endpoints, fields, or env vars.
---

Integrate a target application with OmniAPI. Follow these phases in order; do not skip the analysis phase.

## 0. Locate OmniAPI

Find the OmniAPI source to analyze, in this order: a local clone path the user gives you, `../OmniAPI` or a sibling directory, or clone `https://github.com/Immortep99/OmniApi` read-only if nothing local exists. Never guess its contract from memory — the deployed instance may run a modified fork.

Read `references/omniapi-contract.md` for the baseline contract (endpoints, auth modes, env vars, error shape) as of the version this skill was written against. Treat it as a starting hypothesis, not ground truth: **re-derive it from the actual source** (`src/app.ts`, `src/config.ts`, `src/middleware/auth.ts`, `src/routes/*.ts`, `AGENTS.md`, `docs/*.md`) every time, and flag any drift you find between the reference file and the real repo. If the drift looks non-trivial (new/removed endpoints, changed auth flow), suggest running the `omniapi-contract-sync` skill instead of reconciling it ad hoc here.

**Non-goal**: OmniAPI has no MCP server and no OpenAPI spec. Do not build an MCP connector or generate a client from a fabricated spec — derive types by hand from the routes actually present. If a user asks for MCP-based integration, tell them OmniAPI doesn't expose one today rather than inventing tools.

## 1. Analyze before writing code

Determine and note (do not yet touch the target app's code):

- Target app: language, framework, package manager, existing HTTP client/DI patterns, existing auth/session state, env var and secret handling, test framework, CI.
- OmniAPI instance: `AUTH_MODE` (`global` vs `per-app` — see `AGENTS.md` in OmniAPI for the tradeoff), which login methods are enabled, whether `ADMIN_KEY`/app registration is available to you, whether the target already partially integrates OmniAPI (avoid double implementations).

If the target already has an incompatible auth system, decide (and tell the user) which of these applies before implementing: keep existing auth and add OmniAPI alongside; make OmniAPI the sole identity/session source; migrate accounts; or link identities by stable external ID. Do not silently replace existing auth.

## 2. Plan

Produce a short plan (in chat, or as `.omniapi/integration-plan.md` for larger changes) covering: which OmniAPI endpoints are used, `AUTH_MODE` choice and why, token/session storage strategy for the target platform, files to add/change, error handling approach, and tests to add. Get confirmation before touching files if the integration is nontrivial (new auth flow, migration, or anything touching production data).

## 3. Implement

- Build one central integration layer in the target app (e.g. `src/integrations/omniapi/{client,config,auth,errors,types}`) — never scatter raw `fetch`/`axios` calls to OmniAPI across components.
- Reuse the target's existing HTTP client, DI, config, logging, and test conventions instead of introducing parallel ones.
- Store the OmniAPI base URL, API key, and admin key as env vars, following the target's existing secret-handling convention. See `references/omniapi-contract.md` for the variable names OmniAPI itself expects.
- Pick the platform-appropriate stack guide under `references/stack-guides/` if one matches; otherwise apply `references/stack-guides/generic-rest.md`.
- Follow `references/security-checklist.md` for token storage, error mapping, rate-limit/retry behavior, and input validation on the target side.
- Use `scripts/register-app.sh` to register a new app against a running OmniAPI instance when `AUTH_MODE=per-app` (requires `ADMIN_KEY`).

## 4. Verify

Run the target app's existing typecheck/lint/test/build commands. Add tests for: successful auth flow, invalid/expired token, missing/invalid API key, 401/403/404/429/5xx mapping from OmniAPI, and token redaction in logs. Do not point tests at a production OmniAPI instance — use a local instance, a mock server, or fixtures.

## 5. Report

Summarize: endpoints used, `AUTH_MODE` and why, new env vars (with `.env.example` entries, no real secrets), security decisions, tests added and results, and any manual follow-up (e.g. setting `ADMIN_KEY`/`JWT_SECRET` in the deployment platform). Call out anything you could not verify from the source and had to leave as an open question rather than guessing.

## Related skills

For auditing an integration that already exists (without changing it), use `omniapi-security-review` instead of redoing that work here. For reconciling this skill's `references/omniapi-contract.md` against a changed OmniAPI source, use `omniapi-contract-sync`.
