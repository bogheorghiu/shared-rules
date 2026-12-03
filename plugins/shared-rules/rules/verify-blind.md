# Verify blind — a load-bearing claim gets a check that doesn't know the answer

**The failure mode.** A check run by whoever made a claim re-runs the reasoning that
produced it, so it confirms consistency, not truth. A checker that is told the expected
answer finds it. Both come back "verified", and both look the same as a real check.

**When.** A claim that a deliverable or decision rests on, or whenever the user asks.
Not every sentence: quoted sources and trivia don't need it.

**How to apply.**

- **Least knowledge, open question.** The checker (a fresh-context agent) gets only what
  the check needs, and a question, never a confirmation: "What date did X ship?", not
  "Confirm X shipped June 3."
- **Fix the meaning before it runs.** Write down what confirms, what disconfirms, what a
  null looks like, and who adjudicates a tripped gate: never the session that made the
  claim, because "the check itself was broken" is always available to it. A null ships
  as the finding. One sentence for a small check, the full set for a load-bearing one.
- **Primary source, evidence back.** The checker reaches the fact's own record and returns
  evidence (quote or figure plus source), not just a verdict. An absence or a count is a
  result only as an enumeration with identifiers and the window named: "absent from the
  48 rows read", never "absent from the registry".
- **Audit surprising confidence.** Strong claims made on almost no tool calls are
  reconstruction, not research: check the transcript.
- **Disagreement goes to the user.** If the checker disagrees with the claim, show both;
  never reconcile them silently.
- **Capability matches the check, not the original task.** A small model reading the
  primary source beats a large one reasoning from memory. A different model from the one
  that made the claim is a bonus, not a requirement.
- **Self-check only when unavoidable** (no fresh checker available, or the question can't
  be stripped from context without destroying it), and say it was self-run.

**Lineage.** Blinded assessment in experimental design: the assessor who doesn't know
which arm a subject is in can't see the result they expect.

**Siblings.** `preregister-ship-decision.md` fixes the meaning of a gating test before
it runs; this rule applies the same to a single claim. `falsification-station-per-handoff.md`
puts a check at every hand-off; this rule says how that check must be framed.
`verify-delegated-work-against-artifacts.md` covers an agent's report on its own work.
