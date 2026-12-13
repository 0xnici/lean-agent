# MEMORY.md - Lightweight Domain Index

This file is a routing index, never a log dump and never a secret store. Keep active notes in the matching domain file and archive finished items to `knowledge/history/`.

## Core Pointers
* Routing & session hygiene: `ROUTING.md`
* Active task state: `STATE.md`
* Operating rules, Red Lines & Privacy: `AGENTS.md`
* Default context ignore rules: `.agentignore`

## Active Domain Files (Load On-Demand via `ROUTING.md`)
* `memory/work.md` - Primary work SOPs, active deliverables, audit checklists.
* `memory/dev.md` - Engineering stack, repo conventions, debugging notes.
* `memory/content.md` - Style guides, active drafts, publishing checklists.

## On-Demand Knowledge & Cold Archive (0 KB Startup Overhead)
* `knowledge/` - Large reference skills, manuals, and static checklists loaded strictly on demand.
* `knowledge/history/` - Completed projects, old audits, handoff archives, and historical notes. Never auto-loaded.

## Session Hygiene & Anti-Bloat Rules
* Run one session per phase or task; write a short handoff note before `cls` or compaction.
* Never resume a finished agent session just to rediscover what it already knew; start fresh with the handoff note.
* Never append daily chat logs, raw tool dumps, or credentials here. Trigger cleanup if always-on approaches 22 KB or any domain file approaches 8 KB.
