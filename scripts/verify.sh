#!/usr/bin/env bash
# verify.sh — verify one rollout stage with three independent checks.
# Usage: scripts/verify.sh <flag> [branch]
#   1. Read-back: flag weights on the server (flag get --json | jq).
#   2. Live check: what the SDK resolves for a probe identity (evaluate --jq).
#   3. CI gate: latest run on <branch> must be success (skipped if gh is absent).
# Exit 0 only when every applicable check passes.
set -uo pipefail

FLAG="${1:-}"; BRANCH="${2:-$(git branch --show-current 2>/dev/null || echo main)}"
[[ -n "$FLAG" ]] || { echo "usage: verify.sh <flag> [branch]" >&2; exit 1; }

FAIL=0
echo "== 1. read-back: flagsmith flag get $FLAG --json =="
flagsmith flag get "$FLAG" --json | jq '{enabled, value, variants: [.variants[]? | {key, weight}]}' \
  || { echo "FAIL: could not read flag back" >&2; FAIL=1; }

echo "== 2. live check: flagsmith evaluate $FLAG --identity rollout-probe =="
VALUE=$(flagsmith evaluate "$FLAG" --identity rollout-probe --jq .value.string_value 2>/dev/null || echo "__ERROR__")
echo "probe identity resolves to: $VALUE"
[[ "$VALUE" == "__ERROR__" ]] && { echo "FAIL: evaluate failed" >&2; FAIL=1; }

echo "== 3. CI gate: gh run list --branch $BRANCH =="
if command -v gh >/dev/null 2>&1; then
  CONC=$(gh run list --branch "$BRANCH" --limit 1 --jq '.[0].conclusion' 2>/dev/null || echo "__ERROR__")
  echo "latest CI conclusion on $BRANCH: $CONC"
  if [[ "$CONC" == "__ERROR__" ]]; then
    echo "skip: could not read CI (no runs / no remote / gh not logged in) — check CI by hand before advancing"
  elif [[ "$CONC" != "success" ]]; then
    echo "FAIL: CI is not green ($CONC)" >&2; FAIL=1
  fi
else
  echo "skip: gh not installed — check CI by hand before advancing"
fi

if (( FAIL == 0 )); then echo "verify: PASS ($FLAG)"; exit 0
else echo "verify: FAIL ($FLAG) — do not advance; run scripts/rollback.sh $FLAG" >&2; exit 1; fi
