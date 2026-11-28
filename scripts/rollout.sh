#!/usr/bin/env bash
# rollout.sh — set one rollout stage for a multivariate Flagsmith flag.
# Usage: scripts/rollout.sh <flag> <percent> [--dry-run]
#   Sets weights on=<percent> / off=<100-percent>, then reads the flag back
#   and refuses to report success unless the weights match.
# Exit codes: 0 ok, 1 bad args / weights do not sum to 100, 2 CLI failed,
#   3 read-back mismatch (flag left as the CLI set it — run rollback.sh).
set -euo pipefail

FLAG="${1:-}"; PCT="${2:-}"; DRY_RUN="${3:-}"
if [[ -z "$FLAG" || -z "$PCT" ]]; then
  echo "usage: rollout.sh <flag> <percent> [--dry-run]" >&2; exit 1
fi
if ! [[ "$PCT" =~ ^[0-9]+$ ]] || (( PCT < 0 || PCT > 100 )); then
  echo "error: percent must be an integer 0-100, got '$PCT'" >&2; exit 1
fi
OFF=$((100 - PCT))
SUM=$((PCT + OFF))
(( SUM == 100 )) || { echo "error: weights do not sum to 100" >&2; exit 1; }

CMD=(flagsmith flag update "$FLAG" --weight "on=$PCT" --weight "off=$OFF" --yes)
if [[ "$DRY_RUN" == "--dry-run" ]]; then
  printf 'dry-run: %s\n' "${CMD[*]}"
  printf 'dry-run: flagsmith flag get %s --json | jq .variants\n' "$FLAG"
  exit 0
fi

echo "stage: $FLAG -> on=$PCT% off=$OFF%"
UPDATE_OUT=$("${CMD[@]}" --json 2>&1) || { echo "error: flag update failed: $UPDATE_OUT" >&2; exit 2; }
echo "$UPDATE_OUT" | jq -r '"update: \(.feature.name // .feature // "?")"' 2>/dev/null || echo "$UPDATE_OUT" | head -2

# Read-back: the weights on the server must be the ones just set.
READBACK=$(flagsmith flag get "$FLAG" --json | jq -r '[.variants[]? | "\(.key)=\(.weight)"] | join(" ")')
echo "read-back: $READBACK"
case " $READBACK " in
  *"on=$PCT"* | *"on=$PCT %"*) ;;
  *) echo "error: read-back mismatch — expected on=$PCT, got: $READBACK" >&2
     echo "run: scripts/rollback.sh $FLAG" >&2; exit 3 ;;
esac
case " $READBACK " in
  *"off=$OFF"*) ;;
  *) echo "error: read-back mismatch — expected off=$OFF, got: $READBACK" >&2
     echo "run: scripts/rollback.sh $FLAG" >&2; exit 3 ;;
esac
echo "ok: $FLAG at on=$PCT% off=$OFF%"
