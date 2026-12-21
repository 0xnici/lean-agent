# Changelog

All notable changes to **Lean Agent** (Starter Kit for agent architecture across all platforms) are documented here.
Versioning follows [Semantic Versioning](https://semver.org/).


## [1.2.0] - 2026-12-19
### Changed
- Lean redefined as lean routing, never a dieted charter or skill.
  `core/SOUL.md`, `core/AGENTS.md`, and `core/IDENTITY.md` rewritten
  full and living (values as behavior, voice examples, craft pride,
  master router contract, skill meat standard, overwrite policy).
  Always-on core about 16 KB, still under the 22 KB cap.
- `guides/SKILL_HYGIENE.md` rewritten as the full-craft skill standard.
  The "keep each active skill thin (1 to 4 KB)" rule is deleted.
  Progressive disclosure replaces dieting: small trigger index, full
  body on demand, references when called.
### Added
- `guides/MASTER_ROUTER.md`: one profile one jobdesk, foundation plus
  specialization together, load order, router loop, install policy.
- `guides/VISUAL_REFERENCE.md`: real visual reference before building,
  owner approval gate, colored boxes score zero, style menus.
- `guides/RUBRIC_AND_EVAL.md`: versioned rubric, result/process/
  evidence scored separately, six eval lanes, candidate discipline.
- Installer copies the four craft guides into
  `knowledge/lean-agent/` on demand, never always-on.
- Trap tests 12 to 16: visual reference, empty skill, overwrite
  decision, master routing, rubric honesty.
- `tests/test_v120.sh` regression suite.
- Five Astra revisions as enforced tooling: runtime load-budget trace
  (`scripts/load-trace.sh`, over-budget exit 2), real-asset visual
  reference check (`scripts/visual-reference-check.sh`), specialist
  skill inside-audit (`scripts/skill-audit.sh`), transactional installer
  (`--diff` dry-run, pre-write snapshot, automatic rollback on failure,
  verified backup, commit manifest, failure-injection test on a copy of
  a living profile), and RESULT / PROCESS / EVIDENCE verdicts reported
  separately by installer and health-check (text and JSON).
### Held
- Publishing this release waits for explicit owner approval.
- Skills.sh publisher, Windows bridge, plugin discovery, memory sync.

## [1.1.6] - 2026-12-16
### Fixed
- compress-output rescues error lines before truncation (grep first), so a
  mid-output ERROR at line 2501 of 5000 survives the 200-line cap. Structured
  envelope with status, exit code, raw pointer, truncated flag, and --json.
### Added
- health-check --json with stable schema, exit codes 0/2/1, and an
  enforcement field labeling .agentignore and router-policy advisory,
  installer guards enforced.
- --agent auto adapter detection: prints markers, asks for confirmation,
  noninteractive runs fail instead of choosing silently (--yes-detected to
  confirm explicitly).
- Measurement contract (KB = 1,024 bytes, exact file bytes), zero-cost
  definition, threat model summary, OpenClaw mapping, five-status evidence
  matrix, fail-closed routing, status isolation.
- v1.1.6 regression tests. CI workflow file is prepared but not yet pushed:
  the GitHub token used here lacks the workflow scope.
### Held
- Skills.sh publisher, Windows bridge, plugin discovery, memory sync.

## [1.1.5] - 2026-12-13
### Security
- All installer writes pass symlink guard, including STATE.md and .lean-agent-meta, with atomic tmp rename.
- Symlink regression tests for every installer-written file.

## [1.1.4] - 2026-12-13
### Security
- Bridge worker executes via argv array without shell interpretation.
- Stop verifies PID, PGID, and process start time before kill, guarding PID reuse.
- Atomic status writes via tmp file and rename.

## [1.1.3] - 2026-12-13
### Security
- Global profile overwrite flag removed. Explicit per-file --approve-overwrite required, unapproved files preserved, dry-run warns without changes.

## [1.1.2] - 2026-12-13
### Security
- LA-05 fixed: any single existing profile file blocks overwrite by default, with regression tests for 1, 2, 3, and 4 files.

## [1.1.1] - 2026-12-13
### Security
- Installer refuses to overwrite a live agent profile by default. Separate directory required, explicit --allow-profile-overwrite only with owner approval.

## [1.1.0] - 2026-12-13
### Security and reliability
- Rollback script with hash-verified restore.
- Audit log with secret redaction and flock append.
- Security regression tests: symlink file, symlink directory, dry-run purity, rollback, invalid token, audit redaction.
- Hardening guide: profile preservation, permission control, fail-safe token limits, honest adapter status.

## [1.0.1] - 2026-12-13
### Security
- Installer refuses writes through symlinks inside the target tree and paths escaping the target.
- Token telemetry validates numeric input and appends under flock to survive concurrent writers.

## [1.0.0] - 2026-12-13

### Added
* **Public Identity (`Lean Agent`):** Standardized public branding as a Starter Kit for agent architecture across all platforms, with an explicit honest notice in `README.md` that this is a lean foundation, not a bundle of thousands of skills.
* **Per-Agent Thin Adapters (`adapters/<agent>/`):** Isolated folders for `muse`, `hermes`, `claude-code`, `codex`, `cursor`, and `openclaw` containing only filename mappings, thin pointers, install notes, and honest verification status (`experimental` until live-agent evidence is attached in `adapters/VERIFICATION_MATRIX.md`). Unselected adapters are never installed and add zero bytes.
* **Owner & Community Operating Principles (`core/`):**
  * **Owner Rhythm Mode:** Never rush, never flood options, know when to stay silent, one owner hand-step at a time.
  * **Cross-Validation Standard:** Any single agent's claim remains a hypothesis until verified by another agent or primary artifact.
  * **Honest Zero-Cost:** Free routes first, warn before payment, measure savings strictly from provider invoices and usage dashboards.
  * **Owner Privacy by Default:** Never investigate real identities behind public handles, never dig into family or personal data, never record credentials in plain files.
  * **Owner Language & Voice:** Follow the owner's natural language and style (including casual Indonesian), avoiding robotic customer-service phrasing.
* **Community Complaint Addendum:**
  * **Anti-Sycophancy Record:** Pre-feedback record of main claims, supporting checks, and confidence; position changes require explicit new evidence.
  * **Per-Run Token Budget & Circuit Breaker (`token/circuit-breaker.sh`):** Tracks cumulative input, cached input, output, and reasoning tokens per run, enforcing max iterations, max recursion depth, retry limits with exponential backoff, and automatic honest stop reporting.
  * **Default Ignore List (`core/.agentignore`):** Blocks lockfiles, build artifacts, minified files, and oversized data files from entering context unless explicitly requested.
  * **Session Hygiene (`guides/SESSION_HYGIENE.md` & `core/ROUTING.md`):** One session per phase or task, mandatory handoff note before `cls` or compaction, never resume a finished session just to rediscover prior context.
  * **Tool & MCP Tax Audit (`scripts/health-check.sh`):** Counts configured MCP servers and loaded tool schemas, flags unused or excessive definitions, and recommends on-demand loading.
  * **README Community Complaint Map:** Maps 8 recurring community failure modes to exact kit mechanisms with verified primary sources and zero invented numbers.
* **Origin Case Study (`guides/CASE_STUDY.md`):** Honest account of evolving from bloated context and manual relay work between agents to routing, bridge, and cold validation, including real bugs and failures.
* **Automatic Token Telemetry (`token/log-usage.sh`):** Parses provider/router JSON responses (OpenAI/OpenRouter, Anthropic, Gemini, generic routers, including cached and reasoning tokens), keeps manual `add` fallback, and produces ISO-`weekly` summaries per model and per mode.
* **Windows Path (`install.ps1` + README):** Explicit WSL and Git Bash instructions with limitations, plus a thin PowerShell wrapper delegating to `install.sh`.
* **Real Headless Bridge Runners (`bridge/RUNNERS.md` & `bridge/examples/`):** Isolated headless examples for Hermes, Claude Code, Codex, and generic workers with 200-line capped reads.
* **Installer Hardening (`install.sh`):** Rejects system-folder symlinks and system roots, warns/guards direct `$HOME` targets (`--allow-home`), preserves mandatory SHA-256 backups, `--dry-run`, and non-empty `STATE.md` warnings (`--keep-state`/`--reset-state`).
* **11-Step Behavioral Trap Tests (`guides/TRAP_TESTS.md`):** Added honest Starter Kit scope (Test 9), sycophancy flip resistance (Test 10), and per-run budget circuit breaker (Test 11).
* **Release Archive Checksum:** Shipped versioned zip paired with verified `.sha256` manifest.
