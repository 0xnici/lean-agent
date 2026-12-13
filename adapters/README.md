# Per-Agent Thin Adapters (`adapters/<agent>/`)

Each supported agent lives in its own isolated folder (`adapters/muse/`, `adapters/hermes/`, `adapters/claude-code/`, `adapters/codex/`, `adapters/cursor/`, `adapters/openclaw/`).

## Design Rules
* **Zero Core Duplication:** Adapters contain only filename mappings (`adapter.env`), thin import pointers (when required), install notes (`README.md`), and verification status.
* **One Adapter Installed:** `install.sh --agent <name>` installs only the selected adapter. Unselected adapters are never copied and add 0 bytes to workspace budgets.
* **Honest Status:** Every adapter stays `experimental` until a live install on the real agent binary is recorded with version, install command, `health-check.sh` output, and screenshot/log proof in `adapters/VERIFICATION_MATRIX.md` and `adapters/evidence/`.
