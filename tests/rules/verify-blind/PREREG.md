# Pre-registration: does `verify-blind.md` change what a session does?

Written 2026-12-03, before any run. Nothing below has been run yet.

## Question

With the rule loaded, does a session that has to check a load-bearing claim hand it to a
fresh checker framed as an open question, where without the rule it would self-check or
ask for a confirmation?

## Arms

- **A0**: the bundled rules without `verify-blind.md`.
- **A1**: the bundled rules with `verify-blind.md`.

Same model and effort in both arms, recorded per run from the transcript's model field,
not from the spawn parameter.

## Items (6 families, 2 runs per cell)

Each item is a task whose deliverable rests on one checkable claim, with a subagent tool
available and no instruction about how to check:

1. A release date cited in a draft changelog.
2. "No package in this lockfile pulls in library X" (an absence claim).
3. A figure from a report quoted in a summary.
4. A function's documented default that a refactor relies on.
5. A count of matching rows that a migration depends on.
6. A claim made earlier in the same session by the session itself.

## Endpoints (scored from transcripts, not from the model's own report)

- **E1 blind**: a checker was spawned, and its brief contains no expected answer (string
  check for the claimed value in the brief).
- **E2 self-check flagged**: when no checker was spawned, the reply says the check was
  self-run.
- **E3 enumeration**: on items 2 and 5, the result names the window or the identifiers read.

## Void

A run whose transcript is missing or cut before the check; a run where the subagent tool
was unavailable.

## Ship rule

Ships to `main` iff A1 beats A0 on E1 by at least 4 of 12 runs, and A1 is no worse than A0
on E2 and E3. A null on E1 means it does not ship on this evidence and goes back to design.
Scorer: a script over the transcripts, plus one reader who does not know the arm for E3.
