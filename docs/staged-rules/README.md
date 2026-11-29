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
| `details-yield-patterns-persist.md` | Tested 2026-11-11, three rounds: **did not pass** its ship rule. Text here is the round-3 text. Superseded by `keep-the-aim.md`. |
| `keep-the-aim.md` | Drafted 2026-11-13, not tested. Test design: `tests/rule-behaviour/live/keep-the-aim/DESIGN.md`. |
| `keep-the-aim-proposal-2026-11-29.md` | Proposal beside `keep-the-aim.md`, not merged into it, not tested: a worked example (asking permission to reformat the owner's own answer) and a rephrasing that sorts rules by what their aim protects. Needs a cross-vendor blind review and its own pre-registered test first. |
| `name-states-by-what-they-are.md` | Drafted 2026-11-26 from an owner request (Funds Desk redesign), not tested. Overlaps `keep-the-aim.md` and `state-the-why.md` on purpose: treat it as the latest example of the pattern. Proposed ship check in the file. |

The test, its ship rule, every reply and the result are in `tests/rule-behaviour/`
(`PREREG-2026-11-11.md`, section "Result").
