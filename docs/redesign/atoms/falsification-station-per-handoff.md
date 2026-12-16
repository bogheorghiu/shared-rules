# Check each hand-off against the original source

**Why.** Each link in a chain is usually checked only against its neighbour, so an error
from two links back rides through every later check and reads as clean. Observed: a
briefing merged two decisions into one name; a design doc said "use the five prompts"
when only four predated the moment being replayed, so following it would have leaked
held-out material.

**How.** At each hand-off (a doc distilling raw material, a rubric restating ground
truth, a report summarising runs, a briefing for a fresh session), name the source of
truth and check the output against it, not only against the previous summary. The
cheapest station is a fresh reader with no stake, told to report contradictions, not
re-derive the conclusion, per claim: verbatim, paraphrase (with the text), or not found.
Scale to the cost of being wrong: what ships or gates a decision always gets a station; a
scratch note does not.

**Composes with.** `verify-delegated-work-against-artifacts.md` is the case where the
producer reports on itself. `keep-context-to-the-work.md` gives the fresh reader its
brief.
