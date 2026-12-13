# Rule atoms (staged)

For: whoever tests or promotes the shared-rules redesign. Staged draft, not shipped: the
plugin still installs `plugins/shared-rules/rules/`. The owner changes the design;
sessions change atoms through pull requests to `dev`. Stale when the atoms are promoted
or the brief (`docs/redesign/CORE-PROMPT-2026-12-13.md`, PR 50) changes.

## How the atoms compose

Three core atoms decide how every other atom is read:

- `state-the-why.md` writes the reason first, as clear and serious as the imperative.
- `follow-the-why.md` reads it: where the literal how would miss its why, serve the why.
  A how whose why is the user's control is followed by leaving the decision theirs.
- `red-lines-are-gates.md` bounds both: what must hold every time is a gate, and no why
  bends a gate.

The other atoms are hows with their own whys. Each is a why-led suggestion, so
`follow-the-why.md` applies to it, and none of them is absolute, so none needs a gate:

- Trace to the request: `no-drive-by-edits.md` (modifications),
  `no-speculative-structure.md` (additions), `reuse-before-writing.md` (what to build
  from).
- Check against the record, not the account of it: `falsification-station-per-handoff.md`
  (any hand-off), `verify-delegated-work-against-artifacts.md` (a producer reporting on
  itself), `preregister-ship-decision.md` (the decision to ship).
- Carry what the work uses: `keep-context-to-the-work.md`.

Each atom names its neighbours under **Composes with.**; that line is the structure, and
the check below keeps it whole.

## Work and control

PR 45 sorted rules into those that protect the work and those that protect control. With
the why in front, that split is no longer a layer: it is one sentence in
`follow-the-why.md`, because a how that protects who decides has control as its why, and
following that why means asking. Both PR 45 defects that blind review named twice are
answered there: no atom lets an agent write into an instruction file, and an explicit
rule about who decides is never the agent's to reclassify, except the owner's own case
(carrying their own words in as a formality is not authoring).

## Shape, enforced by `tests/atoms.test.sh`

A title, then **Why.**, then **How.**, together at most 180 words; optional **Lineage.**;
then **Composes with.** naming at least one other atom. No other sections, so edge-case
lists can't regrow. Every named atom must exist, every atom must be named by another,
and this README must name every atom. CI runs the check on this folder.

## Where each bundled rule went

Every bundled rule keeps its file name, rewritten as an atom, so rules history and users'
copies line up at promotion. `state-the-why.md` also carries brief item 1 (the why is the
rule). `follow-the-why.md` is the redesign of staged `keep-the-aim.md` and of
`fit-the-means-to-the-aim.md` (PR 48). `red-lines-are-gates.md` is new.

## Promoting

Promotion changes every user's sessions, so first pre-register its test
(`preregister-ship-decision.md`) and run it. Then, when the owner asks: move the atoms
into `plugins/shared-rules/rules/`, run `bash tests/atoms.test.sh plugins/shared-rules/rules`
(every `.md` there loads as a rule, so this map moves to the plugin's README and the
check's README path follows it), record the text with
`bash tools/update-rules-history.sh`, and raise the plugin version.
