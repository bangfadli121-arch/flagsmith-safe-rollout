---
name: flagsmith-safe-rollout
description: Ship a code change behind a Flagsmith flag with a staged rollout (1% -> 10% -> 50% -> 100%) and rollback ready, using the Flagsmith CLI v2. Use when the user asks to release a feature safely, roll a flag out gradually, enable a feature for a percentage of users, or roll back a flagged release. Stops for human approval before any production change and verifies every stage with a read-back.
license: Apache-2.0
compatibility: Requires Flagsmith CLI v2, git, gh, jq; a Flagsmith project bound via flagsmith.json
---

# flagsmith-safe-rollout

Ship one code change behind a flag, roll it out in stages, verify each stage, and be able to roll it back with one command.

## When to use

- The user asks to release, roll out, or enable a feature gradually or safely.
- The user asks to roll back a flagged release.
- A code change is ready and needs a flag before it reaches users.

## When NOT to use

- Setting up an A/B experiment (metrics, winner analysis) — use the experiment flow in `references/EXPERIMENTS.md` after the rollout instead.
- One-off flag reads — run `flagsmith flag get <flag> --json` directly.
- Flag cleanup / stale-flag removal — that is a different job (find, remove dead code, open a PR, archive).

## Arguments

- `<flag>` — flag (feature) name, kebab-case. Required.
- `<change>` — what the code change does, in one sentence. Required.
- `--env <name>` — environment to roll out to (default: the one in `flagsmith.json`).
- `--stages 1,10,50,100` — rollout percentages. Default: `1,10,50,100`.
- `--dry-run` — print every command without running any write. Default: off.
- `--yes` — skip the approval gate. Only use when the user already approved the full staged plan in this conversation.

## Prerequisites

- `flagsmith --version` prints v2.0.0 or newer.
- Authenticated: `flagsmith auth status` succeeds, or `FLAGSMITH_API_KEY` is set (headless/CI — never print the key, never commit it).
- Repo bound: `flagsmith.json` exists (`flagsmith init --project <project>` if not).
- `git status` clean, and CI green on the current branch (`gh run list --branch <branch> --limit 1`).

## Procedure

### 1. Plan — read-only, no writes

1. Capture the current state (this is the rollback baseline). Note: `flag get`
   prints an error and exits 0 when the flag does not exist, so validate the
   output with `jq` before trusting it:
   ```bash
   flagsmith flag get <flag> --json > /tmp/flag-before.json 2>/dev/null
   if jq -e '.feature' /tmp/flag-before.json >/dev/null 2>&1; then
     cp /tmp/flag-before.json .flagsmith-rollout-state.json
   else
     echo '{"exists":false}' > .flagsmith-rollout-state.json
   fi
   ```
2. Check where the flag is already used: `grep -rn "<flag>" --include='*.ts' --include='*.js' --include='*.py' --include='*.go' src/ || true`.
3. Check the flag is wired to the change: the new code must read the flag (SDK `hasFeature` / `getValue`) before it can change behaviour. If the code does not read the flag yet, write that code first, commit it, and wait for CI — do not start the rollout.
4. Print the plan: flag, environment, stages, what each stage enables, and the exact rollback command (`scripts/rollback.sh <flag>`).

### 2. Approval gate — STOP

Show the plan and wait for the user's explicit approval (a plain "yes" to this plan). Do not run any write command before it. If `--dry-run` was passed, print the commands for every stage and stop here.

### 3. Create the flag (skip if it exists)

A percentage rollout needs a multivariate flag with `on` / `off` variants:

```bash
flagsmith feature create <flag> --description "<change>" --value off
flagsmith feature variant add <flag> --key on --value on --weight 0
flagsmith feature variant add <flag> --key off --value off --weight 100
# The flag must be enabled for the SDK to serve variant values at all —
# a disabled flag always returns its default value, whatever the weights say.
flagsmith flag enable <flag> --yes
```

Verify: `flagsmith feature get <flag> --json | jq '.variants'`.

### 4. Roll out, one stage at a time

For each percentage in `--stages`, in order:

```bash
scripts/rollout.sh <flag> <percent>   # sets weights on=<percent> off=<100-percent>, then reads back
```

After each stage, run `scripts/verify.sh <flag>`:

- Read-back: `flagsmith flag get <flag> --json | jq` shows the weights just set. If they differ, stop and run `scripts/rollback.sh <flag>`.
- Live check: `flagsmith evaluate <flag> --identity rollout-probe-<percent> --jq .value` resolves the variant a user in the stage sees.
- CI gate: `gh run list --branch <branch> --limit 1 --jq '.[0].conclusion'` must be `success`. If it is not, stop and roll back.
- Only advance to the next stage when all three checks pass. Between stages, wait for the user to confirm, or for the agreed soak time (default: proceed when checks pass and the user said "continue").

### 5. Finish — 100% and clean up

1. At 100%, the flag is fully on: `flagsmith flag update <flag> --weight on=100 --weight off=0 --yes` (`--yes` is required non-interactively — it is only used here because the plan was approved in step 2).
2. Verify once more with `scripts/verify.sh <flag>`.
3. Fill in `assets/REPORT_TEMPLATE.md` (flag, environment, stages with timestamps, verification evidence, rollback command) and commit it with the change.
4. Optional, only if the user asks: open a PR with `gh pr create --title "Roll out <flag> to 100%" --body-file REPORT.md`.
5. Leave the flag in place for the soak period the user agreed. Removing it is a separate job — do not archive the flag in this skill.

## Safety rules

- Never change a production environment without the approval gate in step 2.
- Never print, copy, or commit an API key or `flagsmith.env`. `FLAGSMITH_API_KEY` stays in the environment only.
- Never run a write command with `--yes` unless the user approved the full plan first.
- Weights must always sum to 100. `scripts/rollout.sh` refuses anything else.
- Any failed check at any stage means: stop, run `scripts/rollback.sh <flag>`, report what failed and what state the flag is in now.
- Rollback is always safe to run: it restores the state captured in `.flagsmith-rollout-state.json`, or disables the flag if it did not exist before.

## Example

Input: flag `new-checkout`, change "one-page checkout replaces the three-step flow", environment `Production`, stages `1,10,50,100`.

Output: plan shown and approved; flag created with `on`/`off` variants; weights set to 1/99, 10/90, 50/50, 100/0 with a passing read-back, probe, and CI check at each stage; `REPORT.md` committed; rollback command recorded as `scripts/rollback.sh new-checkout`.

Demo run (recorded 28 Nov 2026, CLI v2.0.0, local mock Flagsmith API — see `DEMO_RUN.md`): 4 stages, 0 failures, 61 API requests (create, variants, enable, 4× update + read-back, 4× verify, evaluate, rollback). SKILL.md: 116 lines, 1,827 tokens (cl100k_base).
