# Contributing to Lean Agent

Contributions that keep AI agents lightweight, cost-disciplined, privacy-respecting, and verifiable are welcome.

## Core Rules (Please Preserve)

* **Hard Byte Budgets:** Combined size of the 5 always-on files in `core/` must stay well under **22 KB** (starter target under 10 KB). Each `memory/*.md` template must stay under **8 KB**.
* **Zero Adapter Drift:** Each folder in `adapters/<agent>/` contains only filename mapping, thin pointers, install notes, and status. Never duplicate `core/` rules inside an adapter.
* **Evidence-Backed Adapter Status:** Promote an adapter from `experimental` to `verified` only when live agent version, exact install command, `health-check.sh` output, and screenshot/log proof are committed in `adapters/evidence/` and `adapters/VERIFICATION_MATRIX.md`.
* **No Unselected Bloat:** Optional modules (`token/`, `bridge/`) stay strictly opt-in via `--profile` or `--with-token`, and unselected adapters are never installed.
* **No Invented Numbers:** Cite primary sources for architectural claims and measure cost savings strictly from provider invoices and dashboards.
* **Mobile-Friendly Docs:** Keep README cheat sheets and complaint maps as concise bullets (no wide Markdown tables) and avoid em dashes.

## Pull Request Workflow

1. Fork `https://github.com/0xnici/lean-agent`.
2. Create a feature branch (`git checkout -b improve/your-change`).
3. Update `CHANGELOG.md` for any user-facing change.
4. Run `bash tests/test_installer.sh` and confirm all automated suites pass.
5. Open a Pull Request noting exact byte deltas for `core/` and test output.
