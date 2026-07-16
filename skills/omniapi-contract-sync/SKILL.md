---
name: omniapi-contract-sync
description: Re-derives the OmniAPI (https://github.com/Immortep99/OmniApi) API contract directly from its source and reconciles it against the cached reference in skills/omniapi-integrator/references/omniapi-contract.md and any hand-written client types in a target app. Use when OmniAPI has been updated, when someone asks "is our OmniAPI client still accurate?", or before a release that depends on OmniAPI behavior. Does not implement new features — only detects and reports/updates contract drift (endpoints, auth flow, env vars, error shapes).
---

Detect and reconcile drift between OmniAPI's real source and any cached contract description. This skill only synchronizes documentation/types with reality — it does not add integration features (use `omniapi-integrator` for that) and does not silently rewrite a target app's business logic.

## 1. Locate both sides

- The OmniAPI source: a local clone path given by the user, a sibling directory, or a read-only clone of `https://github.com/Immortep99/OmniApi`.
- The cached contract description(s) to check: `skills/omniapi-integrator/references/omniapi-contract.md` in this repo, plus, if invoked from within a target app, any hand-written types/client under that app's `src/integrations/omniapi/` (or equivalent — see `omniapi-integrator/references/stack-guides/`).

## 2. Re-derive the contract from source

Read `src/app.ts`, `src/config.ts`, `src/middleware/auth.ts`, `src/routes/*.ts`, `AGENTS.md`, and `docs/*.md` in the OmniAPI source. Build a fresh list of: routes + methods + auth headers, `AUTH_MODE` behavior, environment variables `config.ts` reads, error response shape, and rate-limit tiers. Use `references/diff-checklist.md` to make sure nothing gets skipped.

Do not rely on git history or commit messages alone — read the current file contents, since a stale comment or half-finished change can mislead.

## 3. Diff against the cached description

Compare the freshly derived contract to `omniapi-integrator/references/omniapi-contract.md` line by line. Classify each difference as:
- **Addition** — new endpoint/env var/field not yet documented.
- **Removal** — documented but no longer present in source.
- **Behavior change** — same name, different semantics (e.g. a status code changed, a field became optional/required, a default value changed).

`scripts/diff-contract.sh` can grep both sides for route/env-var tokens as a fast first pass — treat its output as a starting point to verify by reading the actual code, not as the final answer.

## 4. Update

- Update `omniapi-integrator/references/omniapi-contract.md` to match the current source for every confirmed difference. Keep the file's existing structure (tables) rather than restructuring it.
- If invoked against a target app's hand-written client types, update only the specific types/fields that drifted — do not regenerate the whole client, and do not touch business logic that consumes those types beyond what the type change requires.
- Never invent a plausible-looking endpoint or field to fill a gap — if source and docs disagree and you can't tell which is authoritative, flag it instead of guessing (per the running rule: treat executed code as authoritative over docs unless a clearly newer spec says otherwise).

## 5. Report

List: what changed (addition/removal/behavior-change per item), files updated, and anything left unresolved because it couldn't be determined from source alone (e.g. ambiguous intent behind a change visible only as a diff, with no comment explaining it).
