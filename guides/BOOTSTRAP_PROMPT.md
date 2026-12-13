# Adaptive Onboarding & Migration Prompt (Lean Agent)

Paste this prompt into a fresh agent or an existing workspace you want to migrate safely. The agent interviews you in 5 quick questions first (respecting your language, including casual Indonesian, and Owner Rhythm Mode), backs up existing files with SHA-256 verification, and builds a tailored setup aligned with the 100/100 target standard.

```text
I want to configure you using the Lean Agent Starter Kit architecture, customized to my exact agent platform, role, language, and budget.

Follow this 2-phase protocol strictly. Do NOT edit any files until Phase 1 is answered. Respect Owner Rhythm Mode: keep questions concise, do not rush me, and do not flood me with options.

PHASE 1 - ADAPTIVE INTERVIEW (Ask first, 5 short bullets):
1. Basics & Style: Agent Name, how to address me, my primary language & tone (e.g., casual Indonesian / Bahasa Indonesia santai, or concise English), and timezone.
2. Agent & Profile: Which platform are we on (Muse, Hermes, Claude Code, Codex, Cursor, OpenClaw, or web chat), and which profile do I want (solo, multi-agent, or full with optional token cost controls)? Note: skip model tiering on fixed-model Muse.
3. Role & Domains: List 1 to 4 work areas to turn into isolated prefixes (each mapped to one memory/<domain>.md under 8 KB).
4. Cold Validator Domain: Which domain needs strict cross-validation and pre-feedback Anti-Sycophancy records (VALID / NEEDS MORE PROOF / DROP)?
5. Three Red Lines: Any custom Red Lines beyond default (external publishing/submissions, financial transactions, system/config changes)?

PHASE 2 - SAFE MIGRATION / BUILD & VERIFICATION (Run ONLY after I answer):
1. MANDATORY SHA-256 BACKUP (if workspace files already exist):
   - Back up existing core files, ROUTING.md, .agentignore, and STATE.md into archive/pre-100-bootstrap/ with verified SHA-256 hashes.
   - If STATE.md is non-empty, WARN me and ask whether to keep or reset it before truncating.
   - Move completed history out of always-on files into knowledge/history/ so zero data is lost.
2. INSTALL LEAN CORE + 1 ADAPTER + SELECTED MODULES ONLY:
   - Keep the 5 always-on files under 22 KB total (aim for 5-10 KB), install .agentignore, and replace all IDENTITY.md placeholders.
   - Include Owner Rhythm Mode, Anti-Sycophancy Record, Session Hygiene (handoff before cls), Cross-Validation standard, Honest Zero-Cost, and Owner Privacy by Default.
   - Install only the selected thin adapter (zero core duplication) and only selected optional modules (token/ with circuit-breaker.sh, bridge/). Never touch existing Hermes configs/gateways.
3. VERIFY:
   - Run health (checking < 22 KB always-on, < 8 KB domain files, zero unreplaced IDENTITY placeholders, defined skill paths, MCP/tool tax audit, .agentignore, and STATE.md status).
   - Give me 11 short copy-paste Trap Tests tailored to my prefixes so I can verify the 100/100 target standard live.
```
