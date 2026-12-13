# Skill: multi-agent-bridge

Thin skill for dispatching asynchronous tasks to isolated worker lanes via `bridge/dispatch.sh`.

## Rules
* Treat the bridge strictly as a task transport layer; never modify existing workflows, worker configs, or running chat gateways.
* Wrap every `map` lane prompt with a read-only mapping Task Envelope and every `deep` lane prompt with an isolated single-ticket verification Task Envelope.
* Warn before running two lanes concurrently on a shared rate-limited quota unless the owner confirms parallel execution.
* Always read results through `dispatch.sh read <lane> "" 200` (hard cap: 200 lines of `result.md` + `status.json` header) and cross-validate worker claims in Cold Validator mode before reporting.
* Log every ticket outcome in the program tracker (`bridge/TRACKER_TEMPLATE.md`) with sequential IDs (`L-01`, `L-02`, ...).
