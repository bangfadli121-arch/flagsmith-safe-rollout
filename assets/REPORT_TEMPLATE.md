# Rollout report — <flag>

- Flag: `<flag>`
- Change: `<one sentence>`
- Environment: `<name>`
- Date: `<YYYY-MM-DD>`
- Operator approval: `<who approved the plan, when>`

## Stages

| Stage | Weights (on/off) | Time | Read-back | Probe | CI | Result |
|---|---|---|---|---|---|---|
| 1% | 1 / 99 | | | | | |
| 10% | 10 / 90 | | | | | |
| 50% | 50 / 50 | | | | | |
| 100% | 100 / 0 | | | | | |

## State before the rollout

```json
<paste .flagsmith-rollout-state.json>
```

## State after the rollout

```json
<paste flagsmith flag get <flag> --json>
```

## Rollback

```bash
scripts/rollback.sh <flag>
```

## Links

- PR: `<link, if opened>`
- Flagsmith: `https://app.flagsmith.com/project/<id>/environment/<key>/features`
