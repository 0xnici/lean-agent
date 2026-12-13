# Real Multi-Agent Bridge Runner Examples

Every runner below uses an **isolated headless session** (no shared interactive thread, no mutation of profile configs or gateways) and caps result reads at **200 lines** via `./bridge/dispatch.sh read`.

## 1. Hermes Headless (One-Shot Isolated Profile)
* **Script:** `bridge/examples/run-hermes-headless.sh`
* **Command:**
```bash
HERMES_PROFILE_HOME="$HOME/.hermes/profiles/worker1"   BRIDGE_WORKER_CMD="./bridge/examples/run-hermes-headless.sh"   ./bridge/dispatch.sh run h1 map /tmp/task.txt
```
* **Session isolation:** Scopes `HERMES_HOME` to the dedicated profile and runs `hermes chat --query-file <prompt.txt> --oneshot` with stdin closed (`< /dev/null`). Never edits profile configs or touches Telegram/Discord gateways.
* **Read (max 200 lines):**
```bash
./bridge/dispatch.sh read h1 "" 200
```

## 2. Claude Code Headless (`-p` Ephemeral Session)
* **Script:** `bridge/examples/run-claude-headless.sh`
* **Command:**
```bash
BRIDGE_WORKER_CMD="./bridge/examples/run-claude-headless.sh"   ./bridge/dispatch.sh run c1 deep /tmp/task.txt
```
* **Session isolation:** Passes `--no-session-persistence` and `-p` so each ticket runs in an ephemeral isolated session without polluting interactive history.
* **Read (max 200 lines):**
```bash
./bridge/dispatch.sh read c1 "" 200
```

## 3. Codex Headless (`codex exec`)
* **Script:** `bridge/examples/run-codex-headless.sh`
* **Command:**
```bash
CODEX_WORKDIR="/path/to/repo"   BRIDGE_WORKER_CMD="./bridge/examples/run-codex-headless.sh"   ./bridge/dispatch.sh run x1 map /tmp/task.txt
```
* **Session isolation:** Runs `codex exec --sandbox read-only` (owner can override `CODEX_SANDBOX_MODE`) with `prompt.txt` piped to stdin in a non-interactive isolated session.
* **Read (max 200 lines):**
```bash
./bridge/dispatch.sh read x1 "" 200
```

## 4. Generic Headless CLI Runner
* **Script:** `bridge/examples/run-generic-worker.sh`
* **Command:**
```bash
GENERIC_CLI_CMD="my-agent-cli --oneshot --prompt-file"   BRIDGE_WORKER_CMD="./bridge/examples/run-generic-worker.sh"   ./bridge/dispatch.sh run g1 custom /tmp/task.txt
```
* **Session isolation:** Executes inside `dispatch.sh`'s `setsid` process group with closed stdin, isolated ticket directory, and hard timeout.
* **Read (max 200 lines):**
```bash
./bridge/dispatch.sh read g1 "" 200
```
