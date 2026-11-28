# After the rollout — prove it with an experiment (optional)

This skill ships the change. If the user also wants proof that the new version
is better, set up a Flagsmith experiment **after** the rollout reaches 100% —
not during it (starting an experiment locks the flag and turns the rollout on).

The CLI cannot start an experiment on its own; the experiment API is called
through `flagsmith api`. The docs pattern ("Set Up an Experiment with a Coding
Agent", docs.flagsmith.com) is:

```bash
# 1. A warehouse connection must exist on the environment first:
flagsmith api api/v1/environments/<env-key>/warehouse-connections/

# 2. Create the metric (event name is case-sensitive — it must match the event the code sends):
flagsmith api api/v1/environments/<env-key>/experiment-metrics/ --input - <<'EOF'
{"name": "checkout-completed", "aggregation": "occurrence", "direction": "up",
 "definition": {"version": 1, "event": "checkout-completed"}}
EOF

# 3. Create the experiment (do not start it yet):
flagsmith api api/v1/environments/<env-key>/experiments/ --input - <<'EOF'
{"feature": <flag id>, "name": "one-page checkout",
 "hypothesis": "One-page checkout completes more checkouts than the three-step flow",
 "metrics": [{"metric": <metric id>, "expected_direction": "increase"}],
 "experiment_rollout": {"enabled": true, "rollout_percentage": 100,
  "feature_state_value": {"type": "string", "value": "control"},
  "multivariate_feature_state_values": [{"multivariate_feature_option": <variation id>, "percentage_allocation": 50}]}}
EOF

# 4. Start it, then check results (refresh at most once per 5 minutes):
flagsmith api api/v1/environments/<env-key>/experiments/<id>/start/
flagsmith api api/v1/environments/<env-key>/experiments/<id>/results/refresh/
flagsmith api api/v1/environments/<env-key>/experiments/<id>/results/
```

Rules that catch people out:

- Every experiment variation **must have a key** — a variation without a key records no exposure.
- Exposure and conversion are joined per identity — both must use the same identifier.
- The SDK must flush events before the app exits, or conversions are lost.
- Do not use the Flagsmith MCP server to start an experiment — it cannot start one.
