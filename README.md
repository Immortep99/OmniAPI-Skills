# OmniAPI-Skills

Reusable AI skills for securely integrating new and existing applications with [OmniAPI](https://github.com/Immortep99/OmniApi) — a self-hosted backend-as-a-service providing auth (password, email-code, TOTP 2FA, WebAuthn passkeys), per-app API-key routing, and key-value storage.

## Supported application types

Any application that can make HTTPS requests: web apps, desktop apps, mobile apps, CLIs, backend services, bots, automations, AI agents, existing/legacy projects, and greenfield projects with no architecture yet. The skills analyze the target app's actual stack at run time rather than assuming one — see [docs/analysis.md](docs/analysis.md).

## Skills

| Skill | Purpose | Mutates code? |
|---|---|---|
| [`skills/omniapi-integrator`](skills/omniapi-integrator/SKILL.md) | Analyzes a target app and OmniAPI's source, plans, implements, and tests a new or extended integration (auth, KV storage, per-app routing, 2FA, passkeys). | Yes |
| [`skills/omniapi-contract-sync`](skills/omniapi-contract-sync/SKILL.md) | Re-derives OmniAPI's contract from its live source and reconciles it against the cached reference doc and any hand-written client types. | Only the reconciled contract/types |
| [`skills/omniapi-security-review`](skills/omniapi-security-review/SKILL.md) | Audits an existing integration for secret exposure, insecure token storage, missing authorization, and logging hygiene issues. | No, unless explicitly asked to fix findings |

### Which skill do I want?

- "Add login / KV storage / 2FA backed by OmniAPI to my app" → `omniapi-integrator`
- "OmniAPI changed, is our client/docs still accurate?" → `omniapi-contract-sync`
- "Review/audit our existing OmniAPI integration before we ship" → `omniapi-security-review`

## Prerequisites

- The target application's own repository (any stack).
- Access to OmniAPI's source for analysis — a local clone, or these skills will read it from [`Immortep99/OmniApi`](https://github.com/Immortep99/OmniApi) directly.
- For `omniapi-integrator`'s `register-app.sh` helper: a running OmniAPI instance with `AUTH_MODE=per-app` and its `ADMIN_KEY`.

## Installing / invoking a skill

These follow the standard `SKILL.md`-with-frontmatter format (`name` + `description`), so any agent runtime that discovers skills this way (e.g. Claude Code, Claude Agent SDK) picks them up automatically once `skills/<name>/` is on its skill path. Point your agent at this repository, or copy the specific `skills/<name>/` directory into your project's own skills directory.

### Example invocations

```text
Analysiere dieses Repository und integriere OmniAPI entsprechend den vorhandenen Architektur- und Sicherheitskonventionen.
```

```text
Prüfe die bestehende OmniAPI-Integration auf Sicherheitsprobleme, inkonsistente Fehlerbehandlung und fehlende Tests.
```

```text
Synchronisiere die OmniAPI-Vertragsreferenz mit dem aktuellen Quellcode und aktualisiere betroffene Typen/Tests.
```

## Integration modes supported

REST/JSON only — this matches what OmniAPI actually exposes. There is no OpenAPI spec to generate a typed client from (types are hand-derived from the routes actually used) and no MCP server upstream (an MCP connector skill is deliberately not included; see [docs/analysis.md](docs/analysis.md#6--7-skill-architecture-decision-and-reasoning)).

## Security model

Summarized in [docs/security-model.md](docs/security-model.md); build-time rules in [`skills/omniapi-integrator/references/security-checklist.md`](skills/omniapi-integrator/references/security-checklist.md); audit-time rules in [`skills/omniapi-security-review/references/review-checklist.md`](skills/omniapi-security-review/references/review-checklist.md). The core rule across every skill: OmniAPI's contract is re-derived from its real source, never invented.

## Local validation

```bash
python3 scripts/validate-all   # structure, frontmatter, dead links, script syntax
bash scripts/test-all          # shellcheck (or bash -n fallback) on every skill script
python3 scripts/package-all    # builds dist/<skill-name>/skill.zip, enforces the 25 MB cap
```

See [docs/development.md](docs/development.md) for requirements and a Windows-specific caveat on the executable-bit check.

## Packaging

`scripts/package-all` produces one `dist/<skill-name>/skill.zip` per skill (≤ 25 MB each, no build artifacts or dependencies bundled in). `dist/` is gitignored.

## CI

- [`.github/workflows/validate.yml`](.github/workflows/validate.yml) — structure/frontmatter/link/script validation, then packaging, on every push and PR.
- [`.github/workflows/security.yml`](.github/workflows/security.yml) — secret scanning (gitleaks) and a Python dependency audit (pip-audit).

## Extending with more stacks or skills

Stack-specific guidance lives under [`skills/omniapi-integrator/references/stack-guides/`](skills/omniapi-integrator/references/stack-guides/) (`node-typescript.md` is the concrete example; `generic-rest.md` is the stack-agnostic fallback — add a new file there for a stack that deserves more specific guidance). For a new skill entirely, read the architecture-decision reasoning in [docs/analysis.md](docs/analysis.md) first — most new needs fit inside an existing skill's `references/` rather than warranting a fourth skill; see [CONTRIBUTING.md](CONTRIBUTING.md).

## Known limitations

- No OpenAPI/Swagger spec exists for OmniAPI, so the contract reference is hand-maintained and can drift — `omniapi-contract-sync` mitigates this but requires being run, not automatic.
- These skills can't inspect a *deployed* OmniAPI instance's actual runtime configuration (e.g. whether `JWT_SECRET` is really set) — they can only prompt an agent to check/ask.
- `omniapi-security-review`'s and `omniapi-contract-sync`'s helper scripts are pattern/grep-based first passes; every hit needs manual verification, and absence of a hit is not a guarantee of absence of the issue.
- No MCP connector skill, because OmniAPI has no MCP server today (see above).
