# Token Cost Optimization & Per-Run Circuit Breaker

This optional module reduces real spend on paid LLM APIs and multi-model routers while keeping model selection strictly in the workspace owner's hands.

## Fixed-Model Agent Note (Muse)
* **Muse runs on a fixed model.** Model-tiering rules (`router-policy.example.yaml`) do **not** apply to Muse. On Muse, focus on keeping core files lean, respecting `.agentignore`, capping tool reads at 200 lines, and writing handoff notes before `cls`.

## Golden Measurement Rule
* **Measure savings strictly from provider usage dashboards and monthly invoices, NEVER from synthetic benchmark claims.**
* Prioritize free/built-in routes first and warn before any paid spend.

## Cost Controls & Runaway Protection

1. **Prompt Cache Discipline (Stable Prefix First):**
   * Keep the 5 static core files first in context; place dynamic state (`STATE.md`), domain memory, and tool outputs at the tail.
2. **Owner-Controlled Model Tiering:**
   * Route `?`/`fast:` to the owner's cheap model (zero domain memory loaded), routine `dev:`/`edit:` to mid-tier, and `work:` audits to strong models (`token/router-policy.example.yaml`).
3. **Per-Run Token Budget & Circuit Breaker (`token/circuit-breaker.sh`):**
   * Tracks cumulative `input`, `cached_input`, `output`, and `reasoning` tokens per run.
   * Enforces hard ceilings on total run tokens, max iterations, max recursion depth, and retry count with exponential backoff.
   * Triggers an automatic hard STOP (exit code 42) and prints the exact stop reason honestly whenever any limit is crossed.
4. **Context & Tool Output Compression (200-Line Hard Cap):**
   * Pipe noisy outputs through `token/compress-output.sh` (max **200 lines**) and respect `.agentignore`.
5. **Session Hygiene & Compaction:**
   * One session per phase or task, handoff note before `cls`, never resume a finished session to rediscover context (`guides/SESSION_HYGIENE.md`).
6. **Automatic + Manual Telemetry (`token/log-usage.sh`):**
   * `ingest` parses OpenAI/OpenRouter, Anthropic, Gemini, and generic router JSON responses (including cached and reasoning tokens); manual `add` works as fallback; `weekly` prints ISO-weekly totals per model and per mode.
