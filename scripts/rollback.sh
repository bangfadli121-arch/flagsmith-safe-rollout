#!/usr/bin/env bash
# rollback.sh — restore the flag to the state captured before the rollout.
# Usage: scripts/rollback.sh <flag> [--dry-run]
#   Reads .flagsmith-rollout-state.json (written in the Plan step).
#   - If the flag did not exist before: disable it.
#   - Otherwise: restore its previous weights (and enabled state).
# Safe to run at any time, including when nothing has changed yet.
set -euo pipefail

FLAG="${1:-}"; DRY_RUN="${2:-}"
[[ -n "$FLAG" ]] || { echo "usage: rollback.sh <flag> [--dry-run]" >&2; exit 1; }
STATE_FILE=".flagsmith-rollout-state.json"

# The state file must be valid JSON with a .feature field; anything else means
# the Plan step never captured a real baseline — fall back to disabling.
if [[ ! -f "$STATE_FILE" ]] || ! jq -e '.feature' "$STATE_FILE" >/dev/null 2>&1; then
  if [[ -f "$STATE_FILE" ]] && jq -e '.exists == false' "$STATE_FILE" >/dev/null 2>&1; then
    : # recorded "did not exist before" — handled below
  else
    echo "no valid state file $STATE_FILE — safest fallback: disable $FLAG" >&2
    CMD=(flagsmith flag disable "$FLAG" --yes)
    [[ "$DRY_RUN" == "--dry-run" ]] && { printf 'dry-run: %s\n' "${CMD[*]}"; exit 0; }
    "${CMD[@]}"
    echo "rolled back: $FLAG disabled (no prior state recorded)"
    exit 0
  fi
fi

EXISTS=$(jq -r 'if has("exists") then (.exists | tostring) else "true" end' "$STATE_FILE")
if [[ "$EXISTS" == "false" ]]; then
  CMD=(flagsmith flag disable "$FLAG" --yes)
  [[ "$DRY_RUN" == "--dry-run" ]] && { printf 'dry-run: %s\n' "${CMD[*]}"; exit 0; }
  "${CMD[@]}"
  echo "rolled back: $FLAG disabled (it did not exist before the rollout)"
  exit 0
fi

# Restore previous weights, if the state recorded any.
WEIGHTS=$(jq -r '[.variants[]? | "--weight \(.key)=\(.weight)"] | join(" ")' "$STATE_FILE")
ENABLED=$(jq -r '.enabled // empty' "$STATE_FILE")
if [[ -n "$WEIGHTS" && "$WEIGHTS" != "" ]]; then
  # shellcheck disable=SC2086
  CMD=(flagsmith flag update "$FLAG" $WEIGHTS --yes)
  [[ "$DRY_RUN" == "--dry-run" ]] && { printf 'dry-run: %s\n' "${CMD[*]}"; exit 0; }
  "${CMD[@]}" >/dev/null
  echo "rolled back: $FLAG weights restored to: $WEIGHTS"
elif [[ "$ENABLED" == "false" ]]; then
  CMD=(flagsmith flag disable "$FLAG" --yes)
  [[ "$DRY_RUN" == "--dry-run" ]] && { printf 'dry-run: %s\n' "${CMD[*]}"; exit 0; }
  "${CMD[@]}"
  echo "rolled back: $FLAG disabled (was disabled before)"
else
  CMD=(flagsmith flag enable "$FLAG" --yes)
  [[ "$DRY_RUN" == "--dry-run" ]] && { printf 'dry-run: %s\n' "${CMD[*]}"; exit 0; }
  "${CMD[@]}"
  echo "rolled back: $FLAG enabled (was enabled before)"
fi
flagsmith flag get "$FLAG" --json | jq '{enabled, variants: [.variants[]? | {key, weight}]}'
