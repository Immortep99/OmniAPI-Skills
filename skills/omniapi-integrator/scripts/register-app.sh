#!/usr/bin/env bash
# Registers a new app against a running OmniAPI instance (AUTH_MODE=per-app only).
# Requires: OMNIAPI_BASE_URL, OMNIAPI_ADMIN_KEY set in the environment.
#
# Usage: register-app.sh <name> <slug>
# Example: register-app.sh "Mini Game 1" minigame1

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <name> <slug>" >&2
  exit 1
fi

if [[ -z "${OMNIAPI_BASE_URL:-}" || -z "${OMNIAPI_ADMIN_KEY:-}" ]]; then
  echo "Set OMNIAPI_BASE_URL and OMNIAPI_ADMIN_KEY in the environment first." >&2
  exit 1
fi

name="$1"
slug="$2"

curl -sS -X POST "${OMNIAPI_BASE_URL%/}/api/apps" \
  -H "X-Admin-Key: ${OMNIAPI_ADMIN_KEY}" \
  -H "Content-Type: application/json" \
  -d "{\"name\": \"${name}\", \"slug\": \"${slug}\"}"
echo
