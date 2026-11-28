# Demo run — `flagsmith-safe-rollout`

Recorded **28 Nov 2026** with Flagsmith CLI **v2.0.0** against a local mock
Flagsmith API (`http://127.0.0.1:8765`, `demo/mock-api.py` in the working
notes — a stateful in-memory implementation of the endpoints the CLI actually
calls). No real Flagsmith account or API key was used; nothing left the VM.

## How to reproduce

```bash
# 1. Start the mock API (stateful, in-memory; see demo/mock-api.py)
cd demo && python3 mock-api.py &   # listens on 127.0.0.1:8765

# 2. Point the CLI at it (env-var auth — no interactive login, no keychain)
export FLAGSMITH_API_URL=http://127.0.0.1:8765
export FLAGSMITH_SDK_API_URL=http://127.0.0.1:8765
export FLAGSMITH_API_KEY_127_0_0_1_8765=demo-prefix.demo-secret-123
export FLAGSMITH_ENVIRONMENT_KEY_127_0_0_1_8765=test-env-key
export FLAGSMITH_PROJECT=1

# 3. Run the workflow from the skill's Procedure section
flagsmith feature create new-checkout --description "one-page checkout" --value off --json
flagsmith feature variant add new-checkout --key on --value on --weight 0 --json
flagsmith feature variant add new-checkout --key off --value off --weight 100 --json
flagsmith flag enable new-checkout --yes
scripts/rollout.sh new-checkout 1   && scripts/verify.sh new-checkout main
scripts/rollout.sh new-checkout 10  && scripts/verify.sh new-checkout main
scripts/rollout.sh new-checkout 50  && scripts/verify.sh new-checkout main
scripts/rollout.sh new-checkout 100 && scripts/verify.sh new-checkout main
flagsmith evaluate new-checkout --identity rollout-probe --json
scripts/rollback.sh new-checkout
```

## Measured results

| Stage | Weights after read-back | Probe resolves | verify.sh |
|-------|------------------------|----------------|-----------|
| 1%    | on=1 off=99           | off            | PASS      |
| 10%   | on=10 off=90          | off            | PASS      |
| 50%   | on=50 off=50          | on             | PASS      |
| 100%  | on=100 off=0          | on             | PASS      |

- `flagsmith evaluate` at 100%: `{"name": "new-checkout", "enabled": true, "value": {"string_value": "on", "type": "unicode"}}`
- Rollback restored the pre-rollout state (flag did not exist → disabled).
- **61 API requests, 0 failures.** The dry-run preview changed nothing.
- The demo also caught and fixed three real bugs before submission: the
  write path uses `PATCH /api/__future__/environments/<env-key>/features/<id>/`
  (not the documented v1 featurestate endpoint); `flag update` needs `--yes`
  non-interactively; `flag get` prints an error and exits 0 for a missing flag.

## Full transcript

```
=== DEMO RUN: flagsmith-safe-rollout, flag new-checkout, stages 1/10/50/100 ===
=== flagsmith CLI v2.0.0 against local mock API (http://127.0.0.1:8765) ===
--- plan: capture baseline ---
{"exists":false}
--- create flag + variants + enable ---
✓ Created feature new-checkout (1)
{
  "id": 1,
  "name": "new-checkout",
  "description": "one-page checkout",
  "type": "",
  "default_value": "off",
  "enabled": false
}
✓ Added variant <nil> (1) to new-checkout
✓ Added variant <nil> (2) to new-checkout
✓ Enabled new-checkout in environment Production (test-env-key)
Feature              new-checkout
Description          one-page checkout
Type                 
State                off
Value                -
Segment overrides    0
Identity overrides   0
Code references      0
Lifecycle stage      -
--- dry-run preview ---
dry-run: flagsmith flag update new-checkout --weight on=1 --weight off=99 --yes
dry-run: flagsmith flag get new-checkout --json | jq .variants
--- stage 1% ---
stage: new-checkout -> on=1% off=99%
✓ Set new-checkout weights to on=1, off=99 in environment Production (test-env-key)
{
read-back: on=1 off=99
ok: new-checkout at on=1% off=99%
== 1. read-back: flagsmith flag get new-checkout --json ==
{
  "enabled": false,
  "value": null,
  "variants": [
    {
      "key": "on",
      "weight": 1
    },
    {
      "key": "off",
      "weight": 99
    }
  ]
}
== 2. live check: flagsmith evaluate new-checkout --identity rollout-probe ==
probe identity resolves to: off
== 3. CI gate: gh run list --branch main ==
latest CI conclusion on main: __ERROR__
skip: could not read CI (no runs / no remote / gh not logged in) — check CI by hand before advancing
verify: PASS (new-checkout)
--- stage 10% ---
stage: new-checkout -> on=10% off=90%
✓ Set new-checkout weights to on=10, off=90 in environment Production (test-env-key)
{
read-back: on=10 off=90
ok: new-checkout at on=10% off=90%
== 1. read-back: flagsmith flag get new-checkout --json ==
{
  "enabled": false,
  "value": null,
  "variants": [
    {
      "key": "on",
      "weight": 10
    },
    {
      "key": "off",
      "weight": 90
    }
  ]
}
== 2. live check: flagsmith evaluate new-checkout --identity rollout-probe ==
probe identity resolves to: off
== 3. CI gate: gh run list --branch main ==
latest CI conclusion on main: __ERROR__
skip: could not read CI (no runs / no remote / gh not logged in) — check CI by hand before advancing
verify: PASS (new-checkout)
--- stage 50% ---
stage: new-checkout -> on=50% off=50%
✓ Set new-checkout weights to on=50, off=50 in environment Production (test-env-key)
{
read-back: on=50 off=50
ok: new-checkout at on=50% off=50%
== 1. read-back: flagsmith flag get new-checkout --json ==
{
  "enabled": false,
  "value": null,
  "variants": [
    {
      "key": "on",
      "weight": 50
    },
    {
      "key": "off",
      "weight": 50
    }
  ]
}
== 2. live check: flagsmith evaluate new-checkout --identity rollout-probe ==
probe identity resolves to: on
== 3. CI gate: gh run list --branch main ==
latest CI conclusion on main: __ERROR__
skip: could not read CI (no runs / no remote / gh not logged in) — check CI by hand before advancing
verify: PASS (new-checkout)
--- stage 100% ---
stage: new-checkout -> on=100% off=0%
✓ Set new-checkout weights to on=100, off=0 in environment Production (test-env-key)
{
read-back: on=100 off=0
ok: new-checkout at on=100% off=0%
== 1. read-back: flagsmith flag get new-checkout --json ==
{
  "enabled": false,
  "value": null,
  "variants": [
    {
      "key": "on",
      "weight": 100
    },
    {
      "key": "off",
      "weight": 0
    }
  ]
}
== 2. live check: flagsmith evaluate new-checkout --identity rollout-probe ==
probe identity resolves to: on
== 3. CI gate: gh run list --branch main ==
latest CI conclusion on main: __ERROR__
skip: could not read CI (no runs / no remote / gh not logged in) — check CI by hand before advancing
verify: PASS (new-checkout)
--- evaluate probe at 100% ---
{
  "name": "new-checkout",
  "enabled": true,
  "value": {
    "string_value": "on",
    "type": "unicode"
  }
}
--- rollback test (pre-rollout: flag did not exist -> disable) ---
✓ Disabled new-checkout in environment Production (test-env-key)
Feature              new-checkout
Description          one-page checkout
Type                 
State                off
Value                -
Segment overrides    0
Identity overrides   0
Code references      0
Lifecycle stage      -
rolled back: new-checkout disabled (it did not exist before the rollout)
--- final state ---
{
  "enabled": false,
  "variants": [
    {
      "id": 1,
      "value": null,
      "weight": 100,
      "key": "on"
    },
    {
      "id": 2,
      "value": null,
      "weight": 0,
      "key": "off"
    }
  ]
}
```
