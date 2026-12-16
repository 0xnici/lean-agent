# Live-Agent Adapter Verification Matrix

Lean Agent never fabricates live test claims. All 6 adapters pass automated installer, byte-budget, and `health-check.sh` tests in `tests/test_installer.sh`.

## Evidence statuses (five, never blurred)
| Status | Meaning |
|---|---|
| `direct-evidence` | Run on the real agent, log or artifact recorded |
| `reproducible` | Automated test in this repo proves the behavior |
| `manual-compatible` | Tried by hand, no automated proof yet |
| `experimental` | Adapter exists, compatibility is a hypothesis |
| `unverified` | Not tested at all |

Filename match is not behavior verification. A platform name in this file is
not proof. Promotion needs version, OS, command or fixture, result, date,
and a sanitized artifact in `adapters/evidence/`.

Owner-side direct evidence exists for Muse and Hermes bb working under
this architecture in daily use (recorded 2026-12-13 to 2026-12-16), so those
two are `direct-evidence` for the architecture, while their packaged
adapters still need a logged clean install before any `verified` claim.
OpenClaw, Codex, and Cursor remain `experimental`.

## Adapter Status

* **Muse (`adapters/muse/`)**
  * Status: `direct-evidence` (architecture in daily use; packaged adapter clean-install log still pending)
  * Agent version tested: `PENDING`
  * Install command: `./install.sh <workspace> --agent muse --profile solo`
  * Health check result: `PENDING`
  * Proof (`adapters/evidence/`): `PENDING`

* **Hermes (`adapters/hermes/`)**
  * Status: `direct-evidence` (Hermes bb lane in daily use; packaged adapter clean-install log still pending)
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
