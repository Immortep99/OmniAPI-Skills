---
name: omniapi-security-review
description: Audits an existing target-app integration with OmniAPI (https://github.com/Immortep99/OmniApi) for security issues — secret handling, token storage, authorization/ownership checks, error mapping, rate-limit/retry misuse, and logging of sensitive data. Use when asked to review, audit, or harden an OmniAPI integration, or before shipping one to production. Read-only by default — reports findings and severities without changing code unless the user explicitly asks for fixes.
---

Audit a target app's existing OmniAPI integration. This is a review, not an implementation task — report findings; only change code if the user explicitly asks you to apply fixes.

## 1. Locate the integration

Find the target app's OmniAPI integration layer (commonly `src/integrations/omniapi/` or similar — see `omniapi-integrator/references` for the expected shape). If none exists in an obviously centralized place, search for direct calls to the OmniAPI base URL/endpoints across the codebase and note that lack of encapsulation as a finding itself.

## 2. Establish ground truth

Read `omniapi-integrator/references/omniapi-contract.md` for the expected contract, but verify anything security-relevant (auth header requirements, error codes, rate-limit behavior) against the actual OmniAPI source if it's available, since a fork or older version may differ. If the contract reference itself looks stale, say so and suggest `omniapi-contract-sync` — don't let a stale reference produce a false "looks fine" finding.

## 3. Run the checklist

Work through `references/review-checklist.md` systematically — it's organized by category (secrets, token storage, authorization, error handling, network, logging, dependencies, tests) mirroring `omniapi-integrator/references/security-checklist.md`, but from an auditor's "what's wrong" angle rather than a builder's "what to do" angle. `scripts/scan-for-leaks.sh` gives a fast first-pass grep for credential-shaped strings and risky patterns (raw SQL, `localStorage` token writes, disabled TLS checks) — treat hits as leads to verify by reading the surrounding code, not confirmed findings.

## 4. Rate severity

For each finding, assign:
- **Critical** — actual secret exposure, auth bypass, or IDOR/broken-object-level-authorization that's exploitable now.
- **High** — missing authorization check, tokens in insecure client storage, secrets reachable from a client bundle.
- **Medium** — missing rate-limit/retry safeguards, error messages leaking internal detail, missing tests for auth-failure paths.
- **Low** — logging hygiene, missing timeout config, non-security code-quality issues found along the way.

Don't inflate severity to seem thorough, and don't downgrade a real credential leak because it's "just a local dev file" — check whether that file is actually gitignored before assuming it's harmless.

## 5. Report

List each finding with: file/location, severity, concrete exploit scenario (not just "this is bad practice"), and a specific fix recommendation referencing `omniapi-integrator/references/security-checklist.md` where applicable. If the user asked for fixes to be applied, implement only the confirmed findings, least invasively, and re-state which were fixed vs. left as recommendations (e.g. because they need a product decision, like changing `AUTH_MODE`).
