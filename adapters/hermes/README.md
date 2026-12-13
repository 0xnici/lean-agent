# Hermes Adapter (`adapters/hermes/`)

* **Status:** `experimental` (automated installer & health tested; awaiting live-agent evidence)
* **Filename mapping:** Standard root `core/` files + additive `HERMES_POINTER.md`
* **Additive guarantee:** Never touches existing Hermes profile config files, `SOUL` overrides, or running Telegram/Discord gateways.
* **Defined skill directories:** `skills`, `custom-skills`

## Install Command
```bash
./install.sh /path/to/hermes-workspace --agent hermes --profile multi-agent
```
