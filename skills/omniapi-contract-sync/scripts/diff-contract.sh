#!/usr/bin/env bash
# Fast first-pass diff between a cached contract doc and the live OmniAPI source.
# Not authoritative — a token match doesn't confirm semantics are unchanged.
# It only flags candidates for the manual review described in SKILL.md step 3.
#
# Usage: diff-contract.sh <path-to-omniapi-checkout> [path-to-contract-doc]

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <path-to-omniapi-checkout> [path-to-contract-doc]" >&2
  exit 1
fi

OMNIAPI_DIR="$1"
CONTRACT_DOC="${2:-$(dirname "$0")/../../omniapi-integrator/references/omniapi-contract.md}"

if [[ ! -d "$OMNIAPI_DIR/src" ]]; then
  echo "Error: '$OMNIAPI_DIR' does not look like an OmniAPI checkout (no src/)." >&2
  exit 1
fi

echo "== Route paths found in source (grep, method-agnostic) =="
grep -rhoE '\.(get|post|put|patch|delete)\(\s*["'"'"'][^"'"'"']+["'"'"']' "$OMNIAPI_DIR/src/routes" \
  | sed -E 's/.*\(["'"'"']//' | sed -E 's/["'"'"']$//' | sort -u

echo
echo "== process.env.* references found in source =="
grep -rhoE 'process\.env\.[A-Z_]+' "$OMNIAPI_DIR/src" | sort -u

echo
echo "== Route paths mentioned in cached contract doc: $CONTRACT_DOC =="
if [[ -f "$CONTRACT_DOC" ]]; then
  grep -oE '`[./A-Za-z0-9_<>:-]*/[A-Za-z0-9_<>:/-]*`' "$CONTRACT_DOC" | tr -d '`' | sort -u
else
  echo "(contract doc not found at $CONTRACT_DOC — pass its path explicitly)"
fi

echo
echo "Review both lists by hand — this script cannot tell you whether behavior changed, only whether a token appeared or disappeared."
