# Rollback — per scenario

The rollback baseline is `.flagsmith-rollout-state.json`, written in the Plan step
(`flagsmith flag get <flag> --json`). `scripts/rollback.sh <flag>` restores it.
Run rollback whenever a check fails at any stage, or whenever the user says "roll it back".

## Scenario 1 — a stage check fails mid-rollout

```bash
scripts/rollback.sh <flag>
scripts/verify.sh <flag>   # confirms the restored state
```

Weights return to the pre-rollout values (or the flag is disabled if it did not exist).
Tell the user: which stage failed, which check failed, and the flag's state now.

## Scenario 2 — the new code is broken in production (any stage, including 100%)

Fastest path — kill the flag for everyone, then investigate:

```bash
flagsmith flag disable <flag>
flagsmith evaluate <flag> --test && echo "STILL ON — investigate" || echo "confirmed off"
```

Then restore the pre-rollout state with `scripts/rollback.sh <flag>` once the
incident is understood, or leave the flag disabled and file the follow-up.

## Scenario 3 — wrong weights were set (typo, wrong flag)

```bash
# Re-apply the correct weights immediately:
flagsmith flag update <flag> --weight on=<correct> --weight off=<100-correct>
# Then read back:
flagsmith flag get <flag> --json | jq '.variants'
```

If in doubt about the correct values, run `scripts/rollback.sh <flag>` instead —
restoring a known-good state beats guessing.

## Scenario 4 — the flag never existed and the rollout must be abandoned

```bash
scripts/rollback.sh <flag>   # disables it (state file says exists:false)
flagsmith feature delete <flag>   # only if the user explicitly asks — deletes the feature
```

Never delete a feature as part of an automatic rollback. Disabling is enough to
stop the blast radius; deletion is a separate, human-approved decision.

## What rollback never does

- It never touches code, git branches, or CI.
- It never deletes the flag or its variants.
- It never prints or moves an API key.
