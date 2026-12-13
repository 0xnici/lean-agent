# Skill, Rule & MCP Tax Hygiene Guide

Lean Agent is an architectural Starter Kit, not a bundle of thousands of skills. Loading hundreds of unused skills, IDE rules, or MCP servers imposes a hidden token tax on every turn and hurts tool selection accuracy.

## 3-Tier Capability Model
* **Tier 1 - Active (Indexed):** Weekly workflows only. Cap at **< 150-250 active skills**, **<= 5 active MCP servers**, and **<= 20 upfront tool schemas**. Audited automatically by `scripts/health-check.sh`.
* **Tier 2 - Knowledge (On-Demand):** Large reference skills, static manuals, checklists, and style guides live in `knowledge/` (0 KB startup overhead; read strictly on demand).
* **Tier 3 - Archive (Parked):** Unused stacks move to `archive/skills-parked/` with a `MANIFEST.md` logging exact before/after counts so restoring takes one move command.

## Practical Discipline
* Keep each active skill thin (1 to 4 KB).
* Disable or remove unused MCP servers and prefer deferred / on-demand tool loading.
* Run `health` monthly before adding new skills or MCP integrations.
