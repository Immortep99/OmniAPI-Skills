# Contributing

## Adding or changing a skill

1. Work on a feature branch, not `main`.
2. Follow the structure every skill under `skills/` already uses:
   ```
   skills/<skill-name>/
   ├── SKILL.md          # frontmatter: name + description only
   ├── agents/openai.yaml
   ├── references/       # progressive-disclosure detail, linked from SKILL.md
   ├── scripts/           # optional
   └── assets/            # optional — omit if unused
   ```
3. Skill names: lowercase, hyphen-separated, no word "skill" in the name, matching the directory name exactly.
4. Keep `SKILL.md` itself compact and imperative — push detail into `references/`.
5. Don't invent OmniAPI endpoints, fields, env vars, or behavior. Everything factual about OmniAPI must trace back to its actual source, not assumption. See [docs/analysis.md](docs/analysis.md) for how the existing contract reference was derived.
6. If you change something in `skills/omniapi-integrator/references/omniapi-contract.md`, do it because you re-verified it against OmniAPI's source (or via the `omniapi-contract-sync` skill), not because it seemed plausible.

## Before opening a PR

Run, from the repo root:

```bash
python3 scripts/validate-all   # structure, frontmatter, dead links, script syntax
bash scripts/test-all          # shellcheck (or bash -n fallback) on every skill script
python3 scripts/package-all    # builds dist/<skill-name>/skill.zip, enforces the 25 MB cap
```

All three must pass. CI runs the same commands (see `.github/workflows/validate.yml` and `.github/workflows/security.yml`) plus a secret scan and dependency audit.

## Adding a new skill

Only add a new skill if it has a genuinely separate trigger and output from the existing ones — see the reasoning table in [docs/analysis.md](docs/analysis.md#6--7-skill-architecture-decision-and-reasoning) before splitting further. When in doubt, extend `omniapi-integrator` rather than fragmenting.

## Reporting issues

Use the repository's GitHub issues with the provided templates (`.github/ISSUE_TEMPLATE/`). For anything security-sensitive, follow [SECURITY.md](SECURITY.md) instead of opening a public issue.
