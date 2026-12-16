# ROUTING.md - Single-Room Prefix Switcher & Session Hygiene

Use explicit prefixes so one chat thread or workspace handles multiple domains without context bleed or wasted tokens. Load ONLY the single domain memory mapped to the active prefix.

## Mode Prefixes
* `work:` -> Tag `[WORK]`. Load ONLY `memory/work.md`. Update `STATE.md`. Engage Cold Validator, Anti-Sycophancy Record, and cross-validation discipline.
* `dev:` -> Tag `[DEV]`. Load ONLY `memory/dev.md`. Update `STATE.md`. Focus on verifiable code, commands, and minimal diffs.
* `edit:` -> Tag `[EDIT]`. Load ONLY `memory/content.md`. Update `STATE.md`. Obey stop constraints; never jump ahead past the requested stage.
* `?` or `fast:` -> Tag `[FAST]`. Load **ZERO** domain memory files (`memory/*.md` MUST NOT be read). Route to the owner's cheap model tier when applicable (not applicable on fixed-model Muse). Do NOT modify `STATE.md`.

## Session Hygiene Rules
* **One session per phase or task:** Do not chain unrelated phases into one endless thread.
* **Handoff before `cls` or compaction:** Write a 4-bullet handoff note (Goal, Verified artifacts, Open risks, Next step) into `memory/<domain>.md` or `knowledge/history/` before clearing.
* **Never resume a finished session to rediscover context:** Start a clean session seeded only with the handoff note.

## Control Commands
* `status` -> Read `STATE.md` only. Reply in max 4 lines: Mode, Progress, Related files, Next step. If empty: `No active task in STATE.md.`
* `cls` -> Offer/write a short handoff note if unfinished work exists, then truncate `STATE.md` to 0 bytes. Reply concisely (`STATE cleared. Ready for a new context.`). Never claim chat app history was erased.
* `health` -> Run `scripts/health-check.sh` without changing `STATE.md`:
  1. **Always-on budget:** Sum exact bytes of the 5 core files vs **22 KB (22,528 B)** cap.
  2. **Domain memory budget:** Measure each `memory/*.md` vs **8 KB (8,192 B)** cap (exclude daily logs).
  3. **IDENTITY placeholders:** Flag any unreplaced `<PLACEHOLDER>` tokens in `IDENTITY.md`.
  4. **STATE staleness:** If non-empty and untouched > 48 hours, flag `STALE` and ask to continue or `cls`.
  5. **Defined skill paths:** Count skills strictly inside the selected adapter's skill directories (warn if > 250).
  6. **Tool & MCP tax audit:** Count configured MCP servers and loaded tool schemas, flag unused/excessive entries, and recommend on-demand loading.
  7. **Ignore list check:** Verify `.agentignore` is present.

## Status Isolation
* `status` reads `STATE.md` only. Never leak unrelated memory items, other
  domains, daily logs, or profile facts into a status answer, even when they
  are already in context. Four lines maximum: Mode, Progress, Related files,
  Next step.

## Fail-Closed Routing
* Unknown prefix, missing domain memory, ambiguous mode, or a skill that
  cannot be found: stop and report the exact problem. Never fall back to a
  different mode, memory file, or skill silently.
* A routing cycle or a skill asking for capability outside its mode is a
  hard error, not a reason to widen permissions.
* Noninteractive runs with an ambiguous choice fail with a clear message
  instead of guessing.

## Default Fallback
* If a message without a prefix clearly continues the active task in `STATE.md`, stay in that mode.
* If it is a short standalone question, treat it as `?` (`[FAST]`) with zero domain memory load and zero changes to `STATE.md`.
