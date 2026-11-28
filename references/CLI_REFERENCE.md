# Flagsmith CLI v2 — reference for this skill

Verified against `flagsmith --version` v2.0.0 (`flagsmith <cmd> --help`, 28 Nov 2026).
Full reference: https://flagsmith.github.io/flagsmith-cli/

## Global flags (every command)

| Flag | Meaning |
|---|---|
| `--json` (or `FLAGSMITH_JSON_OUTPUT=1`) | Machine-readable output — always use it in scripts. |
| `--jq <expr>` | Filter JSON output (implies `--json`). The token-saver: fetch one field, not the whole object. |
| `-p, --project <id\|name>` | Project to target. |
| `-e, --environment <sdk-key>` | Environment, as its client-side SDK key. |
| `--api-url <url>` / `FLAGSMITH_API_URL` | Self-hosted API base URL (default `https://api.flagsmith.com`). |
| `--no-input` | Never prompt or open a browser; fail if input is missing. Use in CI. |
| `--yes` | Answer confirmations affirmatively. Only after human approval. |

Auth: `flagsmith login` (browser OAuth) for interactive use; `FLAGSMITH_API_KEY`
(Admin/Master API key) for headless use. `flagsmith auth status` shows which one is active.
Never print the key. Never commit it. Writes need Flagsmith 2.263.0+ on the server.

## Commands used by this skill

| Command | What it does |
|---|---|
| `flagsmith init --project <p>` | Bind the directory to a project (writes `flagsmith.json`). |
| `flagsmith flag list --json \| jq` | List flags in the current environment. |
| `flagsmith flag get <flag> --json` | One flag's state (enabled, value, variant weights). |
| `flagsmith flag update <flag> --enable \| --disable` | Toggle the environment default. |
| `flagsmith flag update <flag> --value <v> [--type string\|integer\|boolean]` | Set the flag value. |
| `flagsmith flag update <flag> --weight <key\|id>=<pct> ...` | Re-weight multivariate variants (repeatable, or comma-separated). Weights must sum to 100. |
| `flagsmith flag update <flag> --segment <id\|name> ...` | Same operations on a segment override instead of the default. |
| `flagsmith flag enable\|disable <flag>` | Shorthand for `flag update --enable/--disable`. |
| `flagsmith feature create <name> [--description] [--value] [--enabled]` | Create a feature. |
| `flagsmith feature create <name> --variants @variants.json` | Create with multivariate variants from a file. |
| `flagsmith feature get <flag> --json` | Feature + its variants. |
| `flagsmith feature variant add <flag> --key <k> --value <v> --weight <n>` | Add a variant. |
| `flagsmith feature variant list\|update\|delete <flag>` | Manage variants (by id or key). |
| `flagsmith segment create <name> --rules @rules.json [--feature <flag>]` | Create a segment (optionally feature-scoped). |
| `flagsmith segment list \| get <segment>` | Inspect segments and their rule trees. |
| `flagsmith evaluate [flag] --identity <id> [--trait k=v]` | What the SDK resolves for an identity (overrides + variant allocation). |
| `flagsmith evaluate <flag> --test` | Exit non-zero when the flag is disabled — a CI gate. |
| `flagsmith evaluate <flag> --jq .value` | One field only, for scripts. |
| `flagsmith environment list \| get \| create \| clone` | Manage environments (by name or API key). |
| `flagsmith api <path> [-F k=v] [--input -]` | Call any Flagsmith endpoint with the CLI's credentials (curl-like). |
| `flagsmith config` | Show resolved context and where each value comes from. |

## Token-efficient patterns

```bash
# One field, not the whole object:
flagsmith flag get new-checkout --json --jq '.enabled'
flagsmith flag get new-checkout --json --jq '[.variants[] | "\(.key)=\(.weight)"]'

# One flag for a gate, no output at all on success:
flagsmith evaluate new-checkout --test && ./deploy.sh

# List names only:
flagsmith flag list --json --jq '.[].feature.name'
```
