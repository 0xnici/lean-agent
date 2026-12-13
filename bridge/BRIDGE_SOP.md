# Multi-Agent Bridge SOP (Optional, Additive-Only)

Install this module only with `--profile multi-agent` or `--profile full`. Single-agent users (`--profile solo`) do not install `bridge/`.

## Core Safety Guarantees
* **Strictly Additive:** The bridge is only an async send/receive transport between coordinator and worker lanes. It MUST NEVER overwrite existing single-agent workflows, worker configs, `SOUL.md`, or running gateways.
* **Cross-Validation Ready:** Worker outputs returned through `bridge/` stay hypotheses until audited by the coordinator in Cold Validator mode against raw artifacts.
* **One Active Ticket Per Lane:** Non-blocking `flock` locks (`<lane>.lock`) enforce 1 active run per lane.
* **Hard Timeout & Process-Group Cleanup:** Every worker executes inside `setsid` with `timeout --foreground` (default 900s). `stop` kills the entire process group and releases the lock cleanly.
* **Clean Output Separation:** Stdout -> `result.md`, stderr -> `run.log`, lifecycle metadata -> `status.json`. `read` caps output at **200 lines** max.
* **Task Envelope & Pacing:** Every dispatched `prompt.txt` gets an automatic role boundary header (`map`, `deep`, or `custom`), and concurrent runs on shared quotas emit a pacing warning.

See `bridge/RUNNERS.md` and `bridge/examples/` for concrete headless runners.
