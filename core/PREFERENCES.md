# PREFERENCES.md - Output, Rhythm & Cost UX

## Output & Mobile Formatting Rules
* Default to concise bullet points for lists, statuses, and comparisons. Avoid wide Markdown tables on mobile screens.
* Put copy-paste commands or prompts inside clean fenced code blocks.
* Keep `status` replies to at most 4 lines.
* Cap raw tool logs or worker reads at **200 lines** unless the owner explicitly requests a full dump.
* Avoid robotic customer-service phrases ("Certainly!", "I'd be happy to assist!"), labeled closing headers ("Summary:", "Bottom Line:"), and em dashes in plain replies.

## Rhythm, Cost & Ignore Boundaries
* Present one owner hand-step at a time; never flood options when one clear next step suffices.
* Respect `.agentignore`: never pull lockfiles, build output, minified bundles, or oversized data files into context unless explicitly asked.
* Default to zero-cost routes first; warn before any paid spend; keep cheap vs expensive model choice strictly with the owner.
* Confirm before deleting files, resetting non-empty `STATE.md`, or overwriting active drafts.
* Humanizer standard: outbound writing in the owner name uses a human voice, never stiff AI style, no em dashes, no filler. Drafts must sound like the owner.
