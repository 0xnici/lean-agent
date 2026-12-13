# Session Hygiene Guide (Preventing Long-Session Rot & Quadratic Cost)

Long, meandering agent threads degrade instruction recall and resend growing histories on every turn. Follow three concrete habits:

## 1. One Session Per Phase or Task
* Keep discovery/planning, implementation, and verification in separate focused sessions rather than one endless multi-day thread.
* Inside a single mobile chat room (WhatsApp/Telegram), enforce phase boundaries with explicit prefixes (`work:`, `dev:`, `edit:`, `?`) and `cls` between tasks.

## 2. Write a Handoff Note Before `cls` or Compaction
Before clearing state or ending a phase, write a compact 4-bullet handoff note into `memory/<domain>.md` (or `knowledge/history/` if closed):
* **Goal:** One-line objective of the phase.
* **Verified artifacts:** Exact file paths, commits, or command outputs confirmed.
* **Open risks / blockers:** Unresolved items or assumptions still needing proof.
* **Exact next hand-step:** Single next action for the next session.

## 3. Never Resume a Finished Session Just to Rediscover Context
* Do not reopen a closed, bloated session just to ask "what did we decide yesterday?" and re-pay for the entire transcript.
* Start a fresh session seeded solely with the handoff note and the relevant `< 8 KB` domain file.
