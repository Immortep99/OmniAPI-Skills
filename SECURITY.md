# Security Policy

## Scope

This repository ships AI skills (instructions, reference docs, and small helper scripts) for integrating applications with [OmniAPI](https://github.com/Immortep99/OmniApi). It does not run a service and holds no user data or production secrets itself. Security issues here typically look like:

- A skill's guidance leading an agent to produce an insecure integration (e.g. recommending insecure token storage, encouraging a fabricated/insecure auth flow, or missing an authorization check it should catch).
- A helper script (`scripts/register-app.sh`, `scripts/diff-contract.sh`, `scripts/scan-for-leaks.sh`) doing something unsafe with credentials or input.
- A CI workflow that could leak secrets (e.g. echoing a secret into logs, or running untrusted PR code with repo secrets available).

For vulnerabilities in OmniAPI itself, report to that repository, not this one.

## Reporting a vulnerability

Do not open a public GitHub issue for a security report. Instead, contact the repository owner ([@Immortep99](https://github.com/Immortep99)) privately, e.g. via a GitHub private security advisory on this repository. Include: the affected skill/script/workflow, the concrete risk, and a reproduction if possible.

## What to expect

- Acknowledgement as soon as reasonably possible.
- A fix or mitigation, then a coordinated disclosure once resolved.
- Credit in the fix's changelog/PR if you'd like it.

## Handling secrets in this repo

- Only `.env.example`-style placeholders are ever committed — never a real `ADMIN_KEY`, `API_KEY`, or JWT.
- CI (`.github/workflows/security.yml`) runs a secret scan and dependency audit on every push/PR; a finding blocks merge until resolved or explicitly documented as a false positive in the PR.
- `scripts/register-app.sh` and other helper scripts read credentials only from the environment, never accept them as bare CLI arguments (which would leak into shell history), and never log them.
