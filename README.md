# Lean Agent

**Starter Kit for agent architecture across all platforms**

[![Version](https://img.shields.io/badge/Version-v1.2.0-informational.svg)](CHANGELOG.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Always-On Core](https://img.shields.io/badge/Always--On%20Core-%3C8%20KB%20(Cap%2022%20KB)-blue.svg)](#non-negotiable-invariants)
[![Profiles](https://img.shields.io/badge/Profiles-solo%20%7C%20multi--agent%20%7C%20full-purple.svg)](#install-profiles)
[![Tests](https://img.shields.io/badge/Verification-Automated%20Tests%20%2B%2011%20Trap%20Tests-brightgreen.svg)](#verification-and-the-100100-target)

A Day-1 and migration-safe Starter Kit for **any AI agent** (Muse, Hermes, Claude Code, Codex, Cursor, OpenClaw, or custom setups), designed to stop context bloat, prevent single-room drift, protect owner privacy, resist sycophancy, and keep paid API or model-router spend under control.

## Honest Expectation Notice

**Lean Agent is a lean, cost-saving agent architecture foundation, not a bundle of thousands of skills.** Loading giant skill packs into an always-on index slows tool selection and burns tokens on every turn. Instead, this Starter Kit keeps a tiny single-source core always on (< 22 KB), isolates active working rules in `memory/` (< 8 KB per domain), ignores noisy build/lock/data files via `.agentignore`, and parks large skills, manuals, and history in `knowledge/` to be loaded strictly on demand.


## Update v1.2.0: Lean Routing, Full Craft, No Diet

The complaint that forced this release, from living with earlier
versions: dieting went too far. The charter shrank to a few hundred
bytes of dry rules, skills became names with headings and no method,
visual references came back as colored boxes, and output quality fell
while every size metric stayed green. v1.2.0 reverses the diet without
giving up lean routing:

* **Living charter:** `SOUL.md`, `AGENTS.md`, and `IDENTITY.md` are
  rewritten full and warm, values translated into behavior, good and
  bad voice examples, craft pride, self-audit. Always-on core is about
  16 KB, still under the 22 KB cap, reached by indexing and pointing,
  never by hollowing out.
* **No thin-skill rule:** the old "keep each active skill thin (1 to
  4 KB)" guidance is deleted. Skills carry full craft, trigger
  description, workflow, examples, failure conditions, versioned
  rubric, evidence of done, and load progressively on demand.
  `guides/SKILL_HYGIENE.md` is now the skill standard, installed as
  `knowledge/lean-agent/SKILL_STANDARD.md`.
* **Master router:** one profile, one jobdesk, full foundation plus
  specialization together. The master captures intent in one sentence,
  loads only needed skills, locks scope and approval gates, runs one
  complete pass, and judges against the rubric
  (`guides/MASTER_ROUTER.md`).
* **Visual reference gate:** real reference images before building,
  owner approval before a large build, colored boxes and text cards
  score zero (`guides/VISUAL_REFERENCE.md`).
* **Rubric and eval:** result, process, and evidence scored separately,
  never averaged away. Trigger, golden task, regression, boundary,
  memory, and install evals gate every version rise. Incomplete
  candidates park as `NEEDS MORE PROOF` with a reopening condition,
  never silently dropped (`guides/RUBRIC_AND_EVAL.md`).
* **Overwrite stays the owner's decision,** per file. Empty default
  charter may be overwritten when the owner decides. Living charter is
  never overwritten without explicit per-file approval, diff, verified
  backup, and rollback. The kit offers the choice, it never locks it.
* **Five Astra revisions, enforced by scripts, not prose:**
  `scripts/load-trace.sh` traces runtime loading against a byte budget
  with order, exact bytes, cumulative total, and reason per file;
  `scripts/visual-reference-check.sh` accepts only real approved image
  or video assets from a manifest, never boxes or text;
  `scripts/skill-audit.sh` opens each specialist `SKILL.md` and fails
  missing trigger, workflow, examples, failure cases, rubric, evidence,
  or boundaries; the installer is transactional (`--diff` dry-run,
  snapshot before first write, automatic rollback on failure, verified
  backup, commit manifest, tested on a copy of a living profile); and
  installer plus health-check print RESULT, PROCESS, and EVIDENCE as
  separate verdicts, never one blended PASS.
* Trap tests grow from 11 to 16, covering colored-box references,
  empty skills, overwrite decisions, master routing, and rubric
  honesty. The four craft guides now install on demand into
  `knowledge/lean-agent/`.

## Update v1.1.6: Errors Survive Truncation, Claims Get Measured

`token/compress-output.sh` now rescues error lines before truncation and
prints a structured envelope (status, exit code, raw pointer, truncated
flag), with a `--json` mode. `scripts/health-check.sh --json` emits a stable
schema with exit codes 0 healthy, 2 warnings, 1 failures, and labels
`.agentignore` and router-policy as advisory, installer guards as enforced.
`--agent auto` probes adapter markers, prints the result, and asks for
confirmation; noninteractive runs refuse to choose silently. Size claims
now carry their measurement contract (KB = 1,024 bytes, exact file bytes)
and zero-cost means the core kit needs no paid service or external API.
Routing is fail-closed and `status` is isolated to `STATE.md` only.
Evidence statuses are five and never blurred: direct-evidence,
reproducible, manual-compatible, experimental, unverified. Muse and
Hermes carry direct evidence for the architecture; OpenClaw, Codex, and
Cursor stay experimental. No formal Verified claim.

## Update v1.1.5: Live Profiles Are Never Overwritten

Lean Agent never overwrites an agent's important files: memory, identity, soul, and working rules stay untouched. The installer refuses a target that looks like a live agent profile and requires a separate directory. Overwriting is possible only with explicit per-file approval using --approve-overwrite <FILE> and owner approval. Backup alone does not make overwriting a live profile safe.

Read the honest origin story, including the real bugs and failures that shaped these rules, in [`guides/CASE_STUDY.md`](guides/CASE_STUDY.md).

## What 100/100 Means Here

"100/100" is a **verifiable target standard** audited by automated installer/filesystem tests (`tests/test_installer.sh`, `scripts/health-check.sh`) and 16 live behavioral trap tests (`guides/TRAP_TESTS.md`). It is not a blanket guarantee across every model, provider, or workspace.

## Architecture Overview

```text
           Any Interface (CLI / IDE / WhatsApp / Telegram / Web)
                                    |
                                    v
                       +-------------------------+
                       |       ROUTING.md        |
                       |   (Prefix Switcher)     |
                       +-------------------------+
                          /      |       |      \
                         /       |       |       \
                  [work:]     [dev:]  [edit:]   [? / fast:]
                     |           |       |           |
                     v           v       v           v
              memory/work.md  dev.md  content.md  (0 domain load)
                (< 8 KB)     (< 8 KB)  (< 8 KB)   (Stateless + cheap tier)
                     \           |       /
                      v          v      v
                       +-------------------------+
                       |  5 Always-On Core Files |
                       |   (< 22 KB Hard Cap)    |
                       |  + .agentignore         |
                       |  + Anti-Sycophancy Rec  |
                       |  + Owner Rhythm/Privacy |
                       +-------------------------+
                          /                   \
           Optional: token/                   Optional: bridge/
      (Cache, Tiering, 200L Cap,         (Async flock, Hard Timeout,
       Circuit Breaker, Telemetry)        Task Envelope, Real Runners)
```

## Community Complaint Map (Evidence-Based Design)

Each common production failure reported across the agent community maps directly to a concrete mechanism in this Starter Kit, grounded in published primary sources (no invented benchmark percentages):

* **Long-session rot (accuracy drops as sessions fill up):**
  * Mechanism: One session per phase/task (`guides/SESSION_HYGIENE.md`), mandatory short handoff note before `cls` or compaction, `< 22 KB` always-on cap, `< 8 KB` domain cap, and cold archive `knowledge/history/`.
  * Sources: Hong, Troynikov, & Huber (Chroma, 2025), *Context Rot: How Increasing Input Tokens Impacts LLM Performance* (`https://www.trychroma.com/research/context-rot`); Liu et al. (TACL 2024), *Lost in the Middle: How Language Models Use Long Contexts* (`https://arxiv.org/abs/2307.03172`).
* **Tool-output dominance (raw logs and dumps crowd out instructions):**
  * Mechanism: Hard **200-line output cap** on worker reads (`bridge/dispatch.sh read`) and verbose tool logs (`token/compress-output.sh`), plus default `core/.agentignore` blocking lockfiles, build output, minified bundles, and oversized data files unless explicitly requested.
  * Sources: Anthropic Engineering (2025), *Effective context engineering for AI agents* (`https://www.anthropic.com/research/effective-context-engineering-for-ai-agents`); Anthropic Engineering (2025), *Code execution with MCP: Building more efficient agents* (`https://www.anthropic.com/research/code-execution-with-mcp`).
* **Hidden MCP and tool-schema tax (dozens of unused tool definitions loaded upfront):**
  * Mechanism: `scripts/health-check.sh` explicitly audits configured MCP servers and loaded tool schemas, flags unused or excessive definitions, and recommends on-demand loading (`knowledge/` and deferred tool search); `guides/SKILL_HYGIENE.md` enforces 3-tier capability parking.
  * Sources: Anthropic Engineering (2025), *Introducing advanced tool use for Claude* (`https://www.anthropic.com/research/advanced-tool-use`); Anthropic Engineering (2025), *Code execution with MCP* (`https://www.anthropic.com/research/code-execution-with-mcp`).
* **Quadratic cost in long multi-turn runs (growing history resent every turn + attention scaling):**
  * Mechanism: Stable static prefix ordering for prompt caching (`token/router-policy.example.yaml`), strict task-boundary compaction with handoff notes (`guides/SESSION_HYGIENE.md`), zero-domain-load `?` / `fast:` mode, and context deduplication.
  * Sources: Vaswani et al. (NeurIPS 2017), *Attention Is All You Need* (`https://arxiv.org/abs/1706.03762`); Anthropic Engineering (2025), *Effective context engineering for AI agents* (`https://www.anthropic.com/research/effective-context-engineering-for-ai-agents`).
* **Sycophancy (flipping a correct verdict just because the user pushes back):**
  * Mechanism: **Anti-Sycophancy Record** in `core/SOUL.md` & `core/AGENTS.md` (write claims, supporting checks, and confidence before reading user pushback; compare challenges against that record; flip only on explicit new evidence), verified by **Trap Test 10**.
  * Source: Sharma et al. (Anthropic, 2023/2025), *Towards Understanding Sycophancy in Language Models* (`https://arxiv.org/abs/2310.13548`).
* **Hallucination (confident guessing instead of abstaining or verifying):**
  * Mechanism: Cold Skeptic Validator (`VALID` / `NEEDS MORE PROOF` / `DROP`), cross-validation standard (one agent's claim is a hypothesis until checked against another agent or raw artifact), strict refusal to invent uninstalled capabilities (**Trap Test 4** & **Trap Test 9**).
  * Sources: Kalai, Nachum, Vempala, & Zhang (2025), *Why Language Models Hallucinate* (`https://arxiv.org/abs/2509.04664`); Ji et al. (ACM Computing Surveys), *Survey of Hallucination in Natural Language Generation* (`https://arxiv.org/abs/2202.03629`).
* **Non-English token overhead (higher token counts and cost for non-English languages):**
  * Mechanism: Routing index kept small while the charter stays alive and full craft loads on demand (reducing repeated always-on tokenization overhead without dieting the agent) while mirroring the owner's chosen language (including casual Indonesian) in replies, paired with concise mobile-bullet replies and per-mode invoice telemetry (`token/log-usage.sh`).
  * Source: Petrov, La Malfa, Torr, & Bibi (NeurIPS 2023), *Language Model Tokenizers Introduce Unfairness Between Languages* (`https://arxiv.org/abs/2305.15425`).
* **Unbounded loops and runaway consumption (agents retrying endlessly and burning credits):**
  * Mechanism: Per-run token budget and circuit breaker (`token/circuit-breaker.sh`) enforcing cumulative input, cached input, output, and reasoning token caps, max iterations, max recursion depth, retry limits with exponential backoff, and hard timeouts (`bridge/dispatch.sh`), verified by **Trap Test 11**.
  * Sources: OWASP Top 10 for LLM Applications - Unbounded Consumption (`https://genai.owasp.org/initiatives/top-10-for-llm-and-genai/`); Anthropic Engineering (2024), *Building effective agents* (`https://www.anthropic.com/research/building-effective-agents`).

## Non-Negotiable Invariants

* **Single source of truth (`core/`):** 5 always-on core files stay under **22 KB total** (fresh starter ships about 16 KB of living charter, deliberately not dieted), paired with default `.agentignore`.
* **Isolated domain memories (`memory/`):** Each active domain file stays under **8 KB** and loads only via its matching prefix.
* **Cold archive & on-demand knowledge:** Large skills and completed history stay parked in `knowledge/` and `knowledge/history/` (0 KB startup overhead).
* **Three Red Lines:** No unauthorized external submissions, no financial/wallet actions, and no system/config edits without explicit target and parameters.
* **Anti-Sycophancy Record, Cold Validator & Cross-Validation:** Pre-feedback claim record for high-stakes verdicts; single-agent claims remain hypotheses until cross-checked.
* **Owner Rhythm Mode:** Never rush, never flood with options, know when to stay silent, one owner hand-step at a time.
* **Honest Zero-Cost & Owner Model Control:** Zero-cost means the core kit needs no paid service or external API; your runtime may still cost money. Free routes first; warn before any paid spend; cheap vs expensive model choice stays with the owner; measure savings strictly from provider invoices.
* **Owner Privacy by Default:** Never investigate public identities behind handles, never dig into family or personal data, never store credentials in plain files.
* **Owner Language & Voice:** Follow the owner's natural language and tone (including casual Indonesian), without robotic customer-service phrasing.

## Per-Agent Thin Adapters (`adapters/<agent>/`)

The installer selects **exactly one** adapter. Unselected adapters are never copied and add zero bytes. Adapters contain only filename mapping, thin pointers, install notes, and status (zero core duplication). Evidence statuses are five and never blurred (`direct-evidence`, `reproducible`, `manual-compatible`, `experimental`, `unverified`). Muse and Hermes carry direct evidence for the architecture in daily use; the rest stay **`experimental`** until a live install is logged in `adapters/VERIFICATION_MATRIX.md`:

* **Muse (`adapters/muse/`):** Status: `direct-evidence` (architecture in daily use; packaged clean-install log pending). Maps `PREFERENCES.md` -> `PROACTIVE_PREFERENCES.md`. Note: Muse uses a fixed model, so `token/` model-tiering does not apply there.
* **Hermes (`adapters/hermes/`):** Status: `direct-evidence` (Hermes bb lane in daily use; packaged clean-install log pending). Strictly additive (`HERMES_POINTER.md`); never touches existing profile configs or gateways.
* **Claude Code (`adapters/claude-code/`):** Status: `experimental`. Thin `CLAUDE.md` pointer using `@` imports to `core/`.
* **Codex (`adapters/codex/`):** Status: `experimental`. Native root `AGENTS.md` layout.
* **Cursor (`adapters/cursor/`):** Status: `experimental`. Thin `.cursorrules` pointer to `core/`.
* **OpenClaw (`adapters/openclaw/`):** Status: `experimental`. Standard root layout mapped to OpenClaw skill paths.

## Install Profiles (Unselected Modules Are Not Installed)

* **`--profile solo`:** Installs `core/` + `.agentignore`, the single selected adapter, `memory/`, `knowledge/history/`, and `scripts/health-check.sh`. Installs neither `token/` nor `bridge/`.
* **`--profile multi-agent`:** Installs `solo` plus optional `bridge/` (async `run`/`status`/`read`/`stop`, per-lane `flock`, hard timeout, Task Envelope, per-program tracker, real headless runner examples). Omits `token/`.
* **`--profile full`:** Installs `solo` plus both `token/` and `bridge/`.
* **Optional flag `--with-token`:** Adds `token/` to `solo` without installing `bridge/`.

## Optional Token Module (`token/`)

* **Prompt cache discipline & owner-controlled model tiering:** Static prefix first; route `?`/`fast:` to cheap models (zero domain load), routine work to mid-tier, audits to strong models (`token/router-policy.example.yaml`). Model tiering does not apply to fixed-model Muse.
* **Per-run budget & circuit breaker (`token/circuit-breaker.sh`):** Tracks cumulative input, cached input, output, and reasoning tokens per run, plus max iterations, max recursion depth, and retry backoff; stops automatically and reports exact stop reason honestly.
* **200-line output compression (`token/compress-output.sh`):** Prevents verbose logs from flooding context.
* **Auto + manual telemetry (`token/log-usage.sh`):** `ingest` parses OpenAI/OpenRouter, Anthropic, Gemini, and generic router JSON (including cached and reasoning tokens); manual `add` works as fallback; `weekly` prints ISO-weekly spend per model and per mode. Reconcile real savings strictly from provider invoices.

## Quickstart (Linux & macOS)

```bash
git clone https://github.com/0xnici/lean-agent.git
cd lean-agent

# 1. Check Starter Kit version & run automated tests
./install.sh --version
bash tests/test_installer.sh

# 2. Preview install without touching your workspace
./install.sh /path/to/workspace --agent claude-code --profile full --dry-run

# 3. Install (mandatory SHA-256 backup of existing core files)
./install.sh /path/to/workspace --agent claude-code --profile full
```

## Windows Support (WSL & Git Bash)

Windows users run Lean Agent via **WSL (recommended)** or **Git Bash**, directly or via the thin PowerShell wrapper `install.ps1` (which delegates directly to `install.sh` with zero duplicated logic):

* **Option 1 - WSL (Recommended, full support including `bridge/`):**
```powershell
wsl bash -lc "cd /mnt/c/path/to/lean-agent && bash tests/test_installer.sh && ./install.sh /mnt/c/path/to/workspace --agent claude-code --profile full"
```
* **Option 2 - PowerShell thin wrapper (`install.ps1`, auto-detects WSL or Git Bash):**
```powershell
.\install.ps1 -TargetDir "C:\Users\you\workspace" -Agent claude-code -Profile solo -WithToken -DryRun
.\install.ps1 -TargetDir "C:\Users\you\workspace" -Agent claude-code -Profile solo -WithToken
```
* **Option 3 - Git Bash directly (for `solo` and `token/`):**
```bash
./install.sh /c/Users/you/workspace --agent cursor --profile solo --with-token
```
* **Windows Limitations (Honest Notes):**
  * `bridge/dispatch.sh` uses Linux `flock`, `setsid`, and POSIX process-group signals (`kill -- -PGID`); run `multi-agent` or `full` profiles inside **WSL**, not native Git Bash.
  * `token/log-usage.sh ingest` and `scripts/health-check.sh` MCP JSON counting use `python3`/`python` when available; manual `log-usage.sh add` and bash fallback work when Python is absent.
  * Install into a dedicated workspace subfolder rather than directly inside `C:\Users\<you>`.

## Installer Safety Guards

* **Mandatory SHA-256 backup:** Existing core files, `ROUTING.md`, `STATE.md`, `.agentignore`, and pointers are backed up to `archive/pre-100-bootstrap-<timestamp>/` with verified `SHA256SUMS.txt` before overwriting.
* **Non-empty `STATE.md` warning:** Warns loudly before resetting any non-empty `STATE.md` (`--keep-state` or `--reset-state`; defaults safely to keeping in non-interactive shells).
* **System symlink rejection:** Rejects symlinks pointing to system directories and direct system directories (`/`, `/etc`, `/usr`, `/bin`, `/var`, `/opt`, `/System`, `/Windows`, etc.).
* **Direct `$HOME` guard:** Warns if the target resolves directly to `$HOME` and pauses unless confirmed interactively or overridden via `--allow-home`.

## Mobile-Friendly Prefix Cheat Sheet

* **`work:`** -> `[WORK]` mode; loads only `memory/work.md`; updates `STATE.md`; Cold Validator, Anti-Sycophancy Record, and cross-validation active.
* **`dev:`** -> `[DEV]` mode; loads only `memory/dev.md`; updates `STATE.md`; verifiable code and minimal diffs.
* **`edit:`** -> `[EDIT]` mode; loads only `memory/content.md`; updates `STATE.md`; obeys stop constraints.
* **`?` or `fast:`** -> `[FAST]` mode; loads ZERO domain memory; cheap model tier (where applicable); does not touch `STATE.md`.
* **`status`** -> Reads `STATE.md` only; replies in max 4 lines.
* **`cls`** -> Writes handoff note if needed, then truncates `STATE.md` to 0 bytes (never claims chat app history was deleted).
* **`health`** -> Audits always-on bytes (< 22 KB), domain files (< 8 KB), `STATE.md` staleness (> 48h), unreplaced `IDENTITY.md` placeholders, defined skill directories, and **loaded MCP servers / tool schemas**.

## Verification and the 100/100 Target

1. Verify release archive checksum: `sha256sum -c lean-agent-v1.1.6-public.sha256.txt` (or `shasum -a 256 -c lean-agent-v1.1.6-public.sha256.txt` on macOS).
2. Run `bash tests/test_installer.sh` to verify installer security, 6 isolated adapters, profiles, byte caps, `health-check.sh` (including MCP/tool tax audit), `token/` (including circuit breaker + auto telemetry), and `bridge/`.
3. Replace `<PLACEHOLDER>` values in `IDENTITY.md` and run `bash scripts/health-check.sh /path/to/workspace`.
4. Run all **16 live behavioral checks** in `guides/TRAP_TESTS.md`.
5. Record live-agent adapter proof in `adapters/evidence/` and update `adapters/VERIFICATION_MATRIX.md`.

## Release Tagging

```bash
git tag -a v1.1.6 -m "Release v1.1.6: Lean Agent Starter Kit"
git push origin v1.1.6
```

## Author & License

Created by [@0xnici](https://github.com/0xnici). Released under the [MIT License](LICENSE). See `CHANGELOG.md` for version history.
