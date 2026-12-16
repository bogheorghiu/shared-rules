# Write the ship rule down before the test that gates it

**Why.** Without a criterion fixed in advance, a disappointing result can always be
reread as a success: "it felt right after glancing at the runs" is always available. A
criterion on disk before the data is what lets a null be reported as a null.

**How.** Before a gating test (a probe battery, an A/B, a benchmark), record the arms,
the endpoints and how each is measured from artifacts rather than self-report, what voids
a run, and "ships iff <observable> clears <bar>". Record any later deviation with its
reason before scoring. A null means it does not ship on that evidence: record the null,
route it back to design, and don't re-derive a success from the same runs. Scale to the
blast radius: a change that reaches other people earns this, a typo fix does not.

**Composes with.** `state-the-why.md`: a rescope is legitimate only with its reason on
record. `verify-delegated-work-against-artifacts.md`: measure from artifacts.
