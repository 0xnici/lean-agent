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
