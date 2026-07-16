# Development

## Requirements

- Python 3.9+ with `pyyaml` installed (`pip install pyyaml`) — used by `scripts/validate-all` and `scripts/package-all`.
- `bash` — used by `scripts/test-all` and every skill's `scripts/*.sh`.
- `shellcheck` (optional locally, present in CI) — `scripts/test-all` falls back to `bash -n` (syntax-only) if it's not installed.

Nothing else needs installing; there is no `package.json`/`requirements.txt` at the repo root by design (see [docs/security-model.md](security-model.md)).

## Local validation loop

```bash
python3 scripts/validate-all
bash scripts/test-all
python3 scripts/package-all
```

Run all three before opening a PR — CI runs the same commands.

## Windows-specific note

`scripts/validate-all` checks that each skill script has the POSIX executable bit set. Windows/NTFS doesn't track that bit the same way Linux does, so on a Windows checkout this check can report a script as "not executable" even though it's correctly marked `100755` in git (verify with `git ls-files --stage <path>`) and will check out executable on Linux/CI/macOS. Treat a Linux CI failure on this check as real; treat a Windows-local failure as a signal to double check the git index, not necessarily a real problem.

## Adding a skill

1. Create `skills/<name>/` with `SKILL.md` + `agents/openai.yaml` at minimum (add `references/`, `scripts/`, `assets/` as needed — see [CONTRIBUTING.md](../CONTRIBUTING.md)).
2. Ground every factual claim about OmniAPI in its actual source (see [analysis.md](analysis.md) for how the existing contract reference was derived) — never extrapolate a plausible-sounding endpoint or field.
3. If the skill ships a script, test it against a real path/instance during development (as done for all three current skills — see the commit history), not just `bash -n`.
4. Run the validation loop above before committing.

## Testing skill scripts against a real OmniAPI checkout

`skills/omniapi-contract-sync/scripts/diff-contract.sh` and `skills/omniapi-security-review/scripts/scan-for-leaks.sh` both take a filesystem path to a checkout/target app as an argument, so they can be smoke-tested directly against a local clone of [OmniAPI](https://github.com/Immortep99/OmniApi) without needing a running instance:

```bash
bash skills/omniapi-contract-sync/scripts/diff-contract.sh /path/to/OmniAPI
bash skills/omniapi-security-review/scripts/scan-for-leaks.sh /path/to/some-target-app
```

`skills/omniapi-integrator/scripts/register-app.sh` needs a *running* OmniAPI instance with `AUTH_MODE=per-app` and a known `ADMIN_KEY` (see `.env.example`) — test it against a local dev instance, never production.

## Releasing / packaging

`python3 scripts/package-all` produces `dist/<skill-name>/skill.zip` for every skill, failing if any exceeds 25 MB. `dist/` is gitignored — it's a build output, not something to commit.
