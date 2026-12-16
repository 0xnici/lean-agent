# OpenClaw Adapter (`adapters/openclaw/`)

* **Status:** `experimental` (automated installer & health tested; awaiting live-agent evidence)
* **Filename mapping:** Standard root `core/` files (no extra pointer required)
* **Defined skill directories:** `skills`, `custom-skills`

## OpenClaw mapping
* `USER.md`: directive format `Always:` / `Never:` / `Prefer:`, within 4,000 characters.
* `IDENTITY.md`: template fields Name / Creature / Vibe / Emoji / Avatar.
* Routing and Output sections live inside `AGENTS.md`.
* `MEMORY.md`: durable facts only; the routing pointer stays in `AGENTS.md`.
* Read `STATE.md` explicitly at session start (BOOT.md hook or an AGENTS.md
  instruction); do not assume the runtime injects it.
* Respect runtime limits: `bootstrapMaxChars`, `bootstrapTotalMaxChars`,
  tool policy, and native model primary/fallbacks. Lean Agent does not
  override them.
* Native OpenClaw subagents and usage reporting come first; the bridge is a
  reference path and the circuit breaker is an external wrapper.
* Health check should detect a live `~/.openclaw/openclaw.json` workspace and
  audit `skills/` plus `.agents/skills/`, the USER.md budget, AGENTS.md
  truncation, and MEMORY.md provenance via the runtime doctor when present.
* Check the adapter against `openclaw --version` before claiming behavior.

## Honest enforcement status
* `.agentignore`: **advisory** on OpenClaw. The runtime is not forced to obey it.
* `router-policy`: **advisory** on OpenClaw.
* Installer symlink and profile guards: **enforced** by `install.sh`.
* `scripts/health-check.sh --json` reports this split in its `enforcement` field.

## Install Command
```bash
./install.sh /path/to/openclaw-workspace --agent openclaw --profile solo
# or probe markers first, with confirmation:
./install.sh /path/to/openclaw-workspace --agent auto
```
