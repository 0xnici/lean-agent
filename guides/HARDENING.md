# Hardening and Non-Intrusive Integration

Lean Agent is an orchestration layer, never a replacement brain or profile.

## Profile preservation
- Never overwrite SOUL.md, AGENTS.md, or IDENTITY.md of a live agent without explicit owner approval.
- Never delete, move, or rewrite old memory automatically.
- Muse, Hermes, OpenClaw, and custom agents keep their own profile, provider, model, tools, and permissions.
- Install into a separate directory. On file conflict, stop and ask the owner.

## Installer safety
- Dry-run first, SHA-256 verified backup, rollback via scripts/rollback.sh.
- Refuses system targets, direct home installs, symlink file writes, and symlink directory escapes.
- Prompt text is not a sandbox. Real limits come from filesystem permissions, process isolation, allowlists, and resource limits.

## Permission control
- New integrations default to read-only.
- Wallet, signing, transactions, final submissions, and reward claims always need specific owner approval for that action, target, and parameters.

## Token and resource limits
- Per-run circuit breaker, validated numeric input, flock-protected telemetry.
- Corrupt usage data fails safe. It never grants extra budget automatically.

## Audit
- scripts/audit-log.sh records install, dispatch, approval, and error events with timestamps.
- Secrets are redacted and never stored in logs.

## Adapter status
- Verified only with real-agent test evidence. Otherwise Experimental or Unsupported.
- No universal compatibility claim without compatibility tests.

## Measurement contract
- KB means 1,024 bytes. Core cap is 22 KB = 22,528 B: the sum of exact file
  bytes (`wc -c`) of the 5 always-on files, measured by
  `scripts/health-check.sh`. Domain cap is 8 KB = 8,192 B per top-level
  `memory/*.md` file, daily logs excluded.
- These are file-size caps, not runtime memory or token guarantees. Peak
  context depends on the runtime, tools, and conversation.
- Zero-cost means the core kit needs no paid service or external API. Your
  agent runtime, model, electricity, and storage may still cost money.

## Threat model (summary)
| Threat | Boundary | Mitigation in kit | Proof |
|---|---|---|---|
| Malicious or bloated skill | Skill dirs are untrusted input | Load on demand only, skill count cap, routing fail-closed | health-check skill audit |
| Prompt injection inside memory | Memory files are data, not instructions | Domain isolation, status isolation, red lines in AGENTS.md | trap tests |
| Secret leak via output | Tool output may contain credentials | compress-output envelope, audit-log redaction, never store secrets in plain files | test_security.sh |
| Symlink or path escape on install | Target tree may be hostile | Installer symlink guards, system path refusal, per-file overwrite approval | test_security.sh |
| Corrupt or stale STATE | Crash mid-write | Atomic tmp rename in installer, staleness warning over 48h | health-check |
| Cross-domain memory read | Modes must not bleed | One domain file per prefix, FAST loads zero domain memory | ROUTING.md, trap tests |
| Advisory rule mistaken for enforcement | `.agentignore`, router-policy | Labeled advisory in docs and health-check JSON; installer guards labeled enforced | health-check --json |

Prompt text is not a sandbox. Real enforcement comes from filesystem
permissions, process isolation, allowlists, and resource limits.
