# Skill Standard: Full Craft, Loaded on Demand

Lean Agent is an architectural starter kit, not a bundle of thousands of
skills. That sentence was misread for a long time, including by its own
authors, as permission to make skills thin. It is not. Loading hundreds
of unused skill bodies on every turn is waste. Hollowing a skill out so
it fits a size target is a different failure, and it produces an agent
that has skill names and no craft.

## The Rule That Replaces "Keep Skills Thin"

There is no thin-skill rule. A skill may be large when the craft is
large. What stays small is the always-loaded index: name plus trigger
description. The body loads when the task matches. References, scripts,
and assets load when the body calls for them. This is progressive
disclosure, and it is how full skills and lean routing coexist.

## What a Real Skill Contains

1. **Trigger description:** what it does, when to use it, and the words
   the owner actually uses, including short prompts and slang.
2. **Workflow in order:** the owner's actual sequence, one default path,
   not a menu of ten equal options.
3. **Worked examples:** good output and bad output, side by side, with
   the reason each passes or fails.
4. **Edge cases and failure conditions:** named, with the exact stop,
   park, or escalation behavior for each.
5. **Versioned rubric:** scored criteria with a pass threshold. Visual
   quality, process compliance, and evidence are scored separately.
6. **Evidence of done:** the artifact, screenshot, test output, or
   receipt that must exist before anyone says finished.
7. **Boundaries:** what is out of scope, what needs owner approval, and
   what must never be done even when asked casually.

A file with headings and none of the above is a template, not a skill.
Audit inside every pack before claiming it is full: count real skills,
read the largest and smallest bodies, and name what is missing.

## Capability Tiers, Without Dieting

* **Tier 1, indexed:** skills for weekly workflows. Only their trigger
  descriptions are always visible.
* **Tier 2, on demand:** full skill bodies, references, manuals, and
  style guides in `knowledge/`, loaded strictly when routed to.
* **Tier 3, parked:** unused stacks move to `archive/skills-parked/`
  with a manifest of exact before and after counts. Parked is not
  deleted, and restoring is one move. A parked skill the router still
  points at is a bug: either restore it or remove the pointer.

Disable unused MCP servers and prefer deferred tool loading. Run
`health` before adding skills, and run the eval suite in
`guides/RUBRIC_AND_EVAL.md` before any pack version rises.

## Audit Inside, Mechanically

Run `scripts/skill-audit.sh path/to/skill ...` before claiming a pack is
full. It opens each `SKILL.md` and fails skills missing a trigger, ordered
workflow, examples, failure cases, rubric, evidence, or boundaries. Pack
size, file count, and skill names are not evidence of craft.
