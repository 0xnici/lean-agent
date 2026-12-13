# Live-Agent Adapter Verification Matrix

Lean Agent never fabricates live test claims. All 6 adapters pass automated installer, byte-budget, and `health-check.sh` tests in `tests/test_installer.sh`, and remain honestly marked **`experimental`** until one real install on the actual agent binary is logged here with proof.

## Adapter Status

* **Muse (`adapters/muse/`)**
  * Status: `experimental`
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent muse --profile solo`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

* **Hermes (`adapters/hermes/`)**
  * Status: `experimental`
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent hermes --profile multi-agent`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

* **Claude Code (`adapters/claude-code/`)**
  * Status: `experimental`
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent claude-code --profile full`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

* **Codex (`adapters/codex/`)**
  * Status: `experimental`
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent codex --profile solo --with-token`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

* **Cursor (`adapters/cursor/`)**
  * Status: `experimental`
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent cursor --profile solo`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

* **OpenClaw (`adapters/openclaw/`)**
  * Status: `experimental`
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent openclaw --profile solo`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

## How to Promote an Adapter to `verified`

1. Run a real install on the live agent binary/workspace.
2. Replace all `<PLACEHOLDER>` fields in `IDENTITY.md`.
3. Record: (a) exact agent version, (b) exact install command, (c) full `bash scripts/health-check.sh <workspace>` output (exit 0), and (d) sanitized log or screenshot proving live compliance with `guides/TRAP_TESTS.md`.
4. Commit proof in `adapters/evidence/<agent>-v<version>.log` (or `.png`) and update status to `verified` in `adapters/<agent>/adapter.env`, `adapters/<agent>/README.md`, this file, and `README.md`.
