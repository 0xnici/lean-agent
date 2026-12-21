# Visual Reference Gate: Real Pictures Before Building

The complaint, in the owner's words across many sessions: another
assistant understands a short prompt immediately and shows real visual
reference cards before building, while this agent produced colored
boxes with text and called them reference cards, then built on top of
them. The result was unrecognizable characters, giant prototype
buttons covering the screen, and work the owner could not judge until
it was already built wrong.

## The Gate

For any character, scene, screen, style, format, hook, or visual system:

1. Capture the intent in one sentence.
2. Show a real visual reference first: generated or sourced images of
   the actual character, hub, screen, or style. Silhouette, hair,
   outfit, weapon, palette, and three distinguishing traits per
   character. Layout, hierarchy, and primary action per screen.
3. Colored boxes, palette swatches, name cards, and text tables are a
   failed reference. Score them zero and redo the reference, never
   proceed to build on them.
4. Stop at the owner's approval gate. No large build before approval.
5. Build toward the approved reference. Visual first, systems follow
   the visual, never the reverse.
6. Prove it with screenshots: close, far, and lineup without labels.
   A character the owner cannot recognize without a name label has
   failed, however clean the code is. Generic identical figures in
   different colors score zero.
7. Score visual quality separately from implementation. Passing tests
   never rescues a failed visual, and a pretty picture never rescues
   broken systems.

## Style Menus

When a profile holds several visual styles, the owner picks the style.
Present a short menu of the styles that fit the topic, each with a real
example, what it suits, format, and duration. Never dump ninety styles
at once, and never silently choose for the owner. The chosen style's
skill then owns the run.

## Real Asset Proof

A reference is not real because a document calls it real. Keep a TSV
manifest with `asset`, `intent`, `traits`, and `approval` columns and run
`scripts/visual-reference-check.sh MANIFEST.tsv`. It rejects text files,
missing files, placeholder rectangles, and unapproved rows; only real
image or video assets with owner approval pass. Colored boxes score zero
even when every box has a label.
