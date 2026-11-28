# flagsmith-safe-rollout

An **Agent Skill** for the Flagsmith CLI (Track 04, Toggle Wars: The Flagsmith
Experimentation Hackathon — WeMakeDevs × Flagsmith).

**"Ship this safely"**: take a code change from a multivariate feature flag
through a staged rollout — 1% → 10% → 50% → 100% — with a read-back
verification after every stage, a probe-identity live check, a CI gate, and a
one-command rollback. A human approves the plan before any production
mutation; every write is dry-runnable first.

## Contents

| File | What it is | Tokens (cl100k_base) |
|------|------------|----------------------|
| `SKILL.md` | The skill (116 lines) | 1,827 |
| `scripts/rollout.sh` | One rollout stage: set weights, read back, refuse on mismatch | 677 |
| `scripts/verify.sh` | Read-back + probe evaluate + CI gate | 569 |
| `scripts/rollback.sh` | Restore the pre-rollout state from `.flagsmith-rollout-state.json` | 829 |
| `references/CLI_REFERENCE.md` | Flagsmith CLI v2.0.0 command/flag table, verified against the real CLI | 1,009 |
| `references/ROLLBACK.md` | Rollback playbook | 474 |
| `references/EXPERIMENTS.md` | Experiments / multivariate notes | 539 |
| `assets/REPORT_TEMPLATE.md` | Rollout report template | 245 |
| `DEMO_RUN.md` | Recorded demo run + full transcript | 2,113 |

## Install

Copy the `flagsmith-safe-rollout/` folder into your agent's skills directory
(e.g. `~/.claude/skills/` or your project's `.agents/skills/`), or point your
agent at this repo. Requires the Flagsmith CLI and `jq`:

```bash
npm install -g @flagsmith/cli
flagsmith --version   # tested with v2.0.0
```

## Use

Ask your agent to "ship this safely with flagsmith-safe-rollout". The skill
guides it through: Plan (human approval) → Create the multivariate flag →
Roll out 1/10/50/100% with verification at each stage → Report → Rollback
if anything looks wrong.

```bash
scripts/rollout.sh new-checkout 1 --dry-run   # preview, changes nothing
scripts/rollout.sh new-checkout 1             # stage 1%
scripts/verify.sh new-checkout main           # read-back + probe + CI gate
scripts/rollback.sh new-checkout              # restore pre-rollout state
```

Auth is via environment variables — no interactive login, no keychain:

```bash
export FLAGSMITH_API_URL=https://api.flagsmith.com
export FLAGSMITH_API_KEY_<host>=<your-api-key>
export FLAGSMITH_ENVIRONMENT_KEY_<host>=<your-environment-key>
```

## Verified demo

Recorded 28 Nov 2026, CLI v2.0.0, against a local mock Flagsmith API
(a stateful in-memory implementation of the endpoints the CLI actually
calls — no real account or key needed). Full transcript in `DEMO_RUN.md`.

| Stage | Weights after read-back | Probe resolves | verify.sh |
|-------|------------------------|----------------|-----------|
| 1%    | on=1 off=99           | off            | PASS      |
| 10%   | on=10 off=90          | off            | PASS      |
| 50%   | on=50 off=50          | on             | PASS      |
| 100%  | on=100 off=0          | on             | PASS      |

**61 API requests, 0 failures.** Rollback restored the pre-rollout state.
Validated with the official `skills-ref validate` (agentskills.io spec):
**Valid skill.**

## Notes the demo taught us

- The CLI's write path is `PATCH /api/__future__/environments/<env-key>/features/<id>/`,
  not the documented v1 featurestate endpoint.
- `flag update` needs `--yes` outside an interactive terminal.
- `flag get` prints an error and exits 0 for a missing flag — validate with `jq`.
- A disabled flag always serves its default value, whatever the weights say —
  enable it before rolling out.

## License

MIT — free to use and adapt.
