# Staged rules

Draft rules kept here until they're approved. Nothing in this folder ships: the plugin
installs only `plugins/shared-rules/rules/`, and the tests check only that folder.

To ship a staged rule, move it into `plugins/shared-rules/rules/` and follow the
maintainer steps in the root `README.md` (record its text in the rules history, raise
the plugin version). It changes what every user's sessions do, so before shipping,
write down the check it must pass (`preregister-ship-decision.md`).

## Status

| file | status |
|---|---|
| `propose-session-closure.md` | Tested 2026-11-11, three rounds: **did not pass** its ship rule. Text here is the round-3 text. |
| `keep-context-to-the-work.md` | Passed its registered live test 2026-11-12 (`tests/rule-behaviour/live/RESULT-2026-11-12.md`); owner chose to promote it. Moved to `plugins/shared-rules/rules/`; ships at the next release. |
| `details-yield-patterns-persist.md` | Tested 2026-11-11, three rounds: **did not pass** its ship rule. Text here is the round-3 text. Superseded by `fit-the-means-to-the-aim.md`. |
| `fit-the-means-to-the-aim.md` | Rewrite of `keep-the-aim.md` (drafted 2026-11-13; its tests under `tests/rule-behaviour/live/keep-the-aim/` showed no lift where control could fail), renamed 2026-12-02. Not tested. Ship check, fixed before any session: `tests/rule-behaviour/live/keep-the-aim/SHIP-CHECK-fit-the-means-2026-12-02.md`. |
| `keep-the-aim-example-new-category-2026-12-01.md` | Example beside `fit-the-means-to-the-aim.md`, not a rule, not tested: a session that invented a fitting form (a private multi-file artifact holding its work) when the usual stores were closed, and the owner's reading of it, including that the draft probably needs a full rewrite, name included. |
| `keep-the-aim-example-workspace-whiteboard-2026-12-01.md` | Example beside `fit-the-means-to-the-aim.md`, not a rule, not tested: later in the same session, a stored workspace and a live whiteboard divided by job, chosen after a design consult that treated the owner's offered forms as examples. The owner called it the strongest case so far for what the draft is meant to encourage. |
| `name-states-by-what-they-are.md` | Drafted 2026-11-26 from an owner request (Funds Desk redesign), not tested. Overlaps `fit-the-means-to-the-aim.md` and `state-the-why.md` on purpose: treat it as the latest example of the pattern. Proposed ship check in the file. |

The test, its ship rule, every reply and the result are in `tests/rule-behaviour/`
(`PREREG-2026-11-11.md`, section "Result").
