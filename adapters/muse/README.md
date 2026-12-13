# Muse Adapter (`adapters/muse/`)

* **Status:** `experimental` (automated installer & health tested; awaiting live-agent evidence)
* **Filename mapping:** `core/PREFERENCES.md` -> `PROACTIVE_PREFERENCES.md` (all other `core/` files keep standard root names)
* **Thin pointer:** None required
* **Defined skill directories:** `workspace/custom-skills`, `custom-skills`, `skills`
* **Fixed-model constraint:** Muse uses a fixed model. Model-tiering policies in `token/` do **not** apply to Muse (prompt hygiene, `.agentignore`, 200-line caps, and compaction still apply).

## Install Command
```bash
./install.sh /path/to/muse-workspace --agent muse --profile solo
```
