# Program Ticket Tracker (`<PROGRAM_NAME>`)

Track dispatched multi-agent tickets cleanly without bloating `MEMORY.md` or `STATE.md`.

## Tickets
* **L-01** | Lane: `h1` (map) | Status: `OPEN` | Hypothesis: `<SHORT_HYPOTHESIS>` | Verdict: `PENDING` | Artifact: `<JOB_ID>`
* **L-02** | Lane: `h2` (deep) | Status: `OPEN` | Hypothesis: `<SHORT_HYPOTHESIS>` | Verdict: `PENDING` | Artifact: `<JOB_ID>`

## Status Legend
* `OPEN` -> Queued or running
* `VALID` -> Raw reproducible proof confirmed
* `NEEDS MORE PROOF` -> Follow-up ticket required
* `DROP` -> Disproved or out of scope (archive when closed)
