## Summary

Describe the improvement, live-agent adapter evidence, or fix briefly.

## Checklist

- [ ] `bash tests/test_installer.sh` passes completely.
- [ ] Combined size of the 5 always-on files in `core/` stays well under 22 KB.
- [ ] Adapters in `adapters/<agent>/` remain thin mappers/pointers with zero duplicated core rules.
- [ ] Any adapter marked `verified` includes live agent version, install command, `health-check.sh` output, and screenshot/log proof in `adapters/evidence/`.
- [ ] Unselected adapters and optional modules (`token/`, `bridge/`) are not installed.
- [ ] `CHANGELOG.md` updated for user-facing changes.
- [ ] No invented benchmark numbers, personal info, credentials, or niche lock-in introduced.
