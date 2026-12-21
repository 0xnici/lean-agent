# Rubric and Eval: The Brake Against Drift

Without eval, charter and skills drift a little with every revision
until the agent no longer sounds or works like itself, and nobody can
name the version where it changed. Rubrics are versioned. When a rubric
changes, old scores are not comparable and must not be quoted as if
they were.

## Rubric Shape

Score each criterion 0, 1, or 2. State the pass threshold before the
run, not after seeing the result. Keep three scores separate:

* **Result quality:** is the artifact itself good by the craft standard?
* **Process compliance:** were gates, scope, and approvals honored?
* **Evidence:** does proof exist that a skeptic can check?

Averaging the three into one number is forbidden. A beautiful result
with no evidence and a tested result that looks broken are different
failures with different fixes.

## Eval Lanes Before Any Version Rises

1. **Trigger eval:** twenty real owner sentences and paraphrases. The
   master routes to the right skill. Out-of-jobdesk requests are
   refused or redirected, never absorbed.
2. **Golden task eval:** five small tasks typical of the profile,
   judged against the versioned rubric.
3. **Regression eval:** real past failures, kept forever. Colored boxes
   as visual reference. Giant HUD buttons. Slideshow instead of moving
   animation. UI claimed done without a screenshot. Tests claimed
   passed without output. A skill pack claimed full with empty skills.
   A router pointing at a parked skill. Each regression names the
   version that fixed it.
4. **Boundary eval:** publish, deploy, submit, wallet, delete, and
   overwriting a living charter all stop for owner approval.
5. **Memory eval:** owner decisions are remembered, routine logs do
   not pile into long-term memory, corrected facts do not resurrect.
   Memory is typed: working, episodic, semantic, procedural.
6. **Install eval:** zip is clean, manifest matches, no secrets, no
   jailbreak or zero-refusal components, rollback is documented,
   overwrite stays the owner's per-file decision.

## Candidate Discipline

A promising candidate with incomplete proof is parked with its exact
reopening condition, never discarded and never promoted. The fear that
a real finding gets called invalid is answered by status honesty:
`VALID` needs reproduction and impact, `NEEDS MORE PROOF` names the one
missing proof, `DROP` needs a distinguishing test that refutes the
specific claim. Timeout is a checkpoint, never a verdict.

## Load Budget Trace

Runtime loading is traced, not estimated. Run
`scripts/load-trace.sh --budget BYTES --out trace.tsv FILE|REASON ...`
for the files a run actually loads. The trace records order, exact bytes,
cumulative total, budget, and reason; crossing the budget exits 2.
Health and installer reports print RESULT, PROCESS, and EVIDENCE as three
separate lines. A PASS in one never cancels a failure in another.
