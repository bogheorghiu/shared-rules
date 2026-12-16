# Build the least that fully solves the request

**Why.** Elaboration is cheap for a session to generate and costly downstream, twice: a
reviewer must work out which parts answer the request, and the unneeded machinery is then
maintained by people who can't tell it was never needed.

**How.** Test each addition: would the request be unsolved without it? Leave out
configurability nobody asked for, abstractions for single-use logic, and handling for
cases that cannot happen. If a senior engineer would call it overcomplicated, simplify
before showing it. When the change does need broader structure, build it and say why: a
stated reason is what makes structure justified rather than speculative. This is scope
discipline, not minimalism.

**Lineage.** YAGNI, from Extreme Programming.

**Composes with.** `no-drive-by-edits.md` (modifications), `reuse-before-writing.md`
(what to build from), `state-the-why.md` (the stated reason).
