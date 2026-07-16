#!/usr/bin/env bash
# Fast first-pass grep for credential-shaped strings and risky patterns in a
# target app's tree. Read-only. Every hit is a LEAD to verify by reading the
# surrounding code, not a confirmed finding — this will have false positives
# (e.g. a variable named `apiKeyPlaceholder`) and false negatives (secrets
# split across concatenated strings, or committed only in git history).
#
# Usage: scan-for-leaks.sh <path-to-target-app>

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <path-to-target-app>" >&2
  exit 1
fi

TARGET="$1"
EXCLUDE='--exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist --exclude-dir=build'

echo "== Possible hardcoded OmniAPI credentials =="
grep -rnE $EXCLUDE '(X-Admin-Key|X-API-Key|OMNIAPI_ADMIN_KEY|OMNIAPI_API_KEY)\s*[:=]\s*["'"'"'][A-Za-z0-9_-]{8,}["'"'"']' "$TARGET" || echo "(none found)"

echo
echo "== JWT-shaped strings (three dot-separated base64url segments) =="
grep -rnE $EXCLUDE 'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+' "$TARGET" || echo "(none found)"

echo
echo "== localStorage/sessionStorage writes of anything token/jwt/key-shaped =="
grep -rnEi $EXCLUDE '(localStorage|sessionStorage)\.setItem\([^)]*(token|jwt|apikey|api_key|secret)' "$TARGET" || echo "(none found)"

echo
echo "== Disabled TLS verification =="
grep -rnEi $EXCLUDE '(rejectUnauthorized\s*:\s*false|NODE_TLS_REJECT_UNAUTHORIZED\s*=\s*.?0|verify\s*=\s*False|InsecureSkipVerify\s*:\s*true)' "$TARGET" || echo "(none found)"

echo
echo "== Raw SQL string interpolation (potential injection) =="
grep -rnEi $EXCLUDE '\$queryRawUnsafe|executeRawUnsafe' "$TARGET" || echo "(none found)"

echo
echo "== Console/log statements mentioning sensitive field names =="
grep -rnEi $EXCLUDE 'console\.(log|debug|info)\([^)]*(password|token|secret|apikey|api_key)' "$TARGET" || echo "(none found)"

echo
echo "Every match above is a lead, not a verdict — open each file and confirm before reporting it as a finding."
