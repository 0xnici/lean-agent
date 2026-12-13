# Origin Case Study: From Context Bloat & Copy-Paste Courier to Lean Agent

This Starter Kit came from fixing a real, messy personal multi-agent workspace that degraded after weeks of daily use. Here is what actually happened, including the failures.

## 1. How the Original Setup Broke

* **Always-on prompt bloat (124 KB):** Core startup files grew past 124 KB as completed tasks and notes kept getting appended. The agent slowed down, burned tokens, and drifted away from earlier instructions.
* **Skill index overload (2,257 skills):** Installing huge skill packs "just in case" polluted tool routing. Most entries were unused frameworks or static manuals masquerading as active skills.
* **Single-room DM context bleed:** Mixing quick side questions, creative scripts, engineering work, and high-stakes audits inside one chat thread caused tone and state to leak across domains.
* **The copy-paste courier trap:** Delegating work to two remote worker agents turned the owner into a manual copy-paste courier between chat apps.

## 2. What Changed (and the Numbers)

* **Trimmed always-on core by 87%:** Moved history to `knowledge/history/` and isolated active rules into `memory/*.md` (< 8 KB each). Always-on startup dropped from **124 KB -> 16.2 KB** (the clean Starter Kit begins under **8 KB**, hard-capped at 22 KB).
* **Trimmed active skills by 90.6%:** Parked unused stacks into `archive/` with a `MANIFEST.md` and shifted static docs to `knowledge/`. Active skills dropped from **2,257 -> 212** with zero assets lost.
* **Added 1-room prefix routing, Cold Validator & Anti-Sycophancy discipline:** Prefixes (`?`, `dev:`, `edit:`, `work:`, `status`, `cls`, `health`) stopped side questions from corrupting `STATE.md`, while high-stakes reviews switched immediately into skeptical cross-validation.
* **Replaced manual copy-paste with an async bridge:** Built a strictly additive `dispatch.sh` with per-lane `flock`, hard timeouts, `setsid` process groups, and 200-line capped reads without touching remote configs or gateways.

## 3. Real Failures & Bugs Caught Along the Way (Honest Log)

* **Failure 1 - Parent-child `flock` lock bug:** In the first bridge smoke test, the parent process held the `flock` descriptor while spawning the background child, causing lock failure. Later, `stop` initially failed to release the lock until fd `9>&-` was explicitly closed in the worker and `timeout --foreground` was run inside `setsid`.
* **Failure 2 - Concurrent lanes hitting free-tier rate-limit fallback:** Running two lanes simultaneously on a shared free quota triggered fallback on both lanes. Fix: added `[pacing-warn]` in `dispatch.sh` and sequential handoffs when sharing quotas.
* **Failure 3 - Role drift on remote workers:** Workers drifted outside scope until automatic **Task Envelopes** were prepended to `prompt.txt` without touching remote worker configs.
* **Failure 4 - Daily logs vs domain memory confusion:** Daily logs grew to 75-535 KB each. Fix: scoped the 8 KB check strictly to top-level `memory/*.md` domain files.
* **Failure 5 - Sycophancy & false-positive pressure:** Without an explicit Cold Validator and pre-feedback anti-sycophancy record, pushback easily nudged an agent to validate a weak 403 staging header. That failure shaped **Trap Test 4** and **Trap Test 10**.
* **Failure 6 - Stdin collision in piped JSON telemetry:** A Python heredoc consumed stdin before piped JSON could be read in `log-usage.sh ingest -`. Switching to `python3 -c` resolved piped ingestion cleanly.

## Takeaway

Reliable agents rarely need 2,000 more skills. They need hard byte budgets, `.agentignore`, clean session handoffs, anti-sycophancy records, per-run circuit breakers, owner-paced interaction, and automated tests that catch regressions early.
