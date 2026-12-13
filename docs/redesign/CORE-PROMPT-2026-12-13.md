# Core prompt: redesign the shared-rules plugin as composable principles

For: whichever thread or project takes on the shared-rules redesign. Written 2026-12-13 from the owner's message in a project thread. The owner changes it; sessions may append inputs, never rewrite the owner's paragraph.

## The owner's direction (rephrased closely, 2026-12-13)

Design atomic principles meant to compose automatically into deliberately designed logical architectures, not a list. Each rule very short, so it is more likely to be read and applied. Examples of atoms: one short rule for deterministic red lines, one for leading with the why, and so on.

1. **The why is the rule.** A rule opens with the situation that needs addressing and why. Then comes the "how", as a suggestion with limits. The reason must equal the imperative in clarity and seriousness. A reason is not a vague explanation. When the why is clear, it shows when the how may be overridden or rewritten, and edge cases follow from it without being listed (the list of edge cases is infinite).
   - Example (owner's wording): "by design, ONLY the owner may control the decision-flow exposed by the board, therefore refrain from ANY authoring of answers of your own in the answer fields of those decisions; carrying over the owner's own words into that field from elsewhere, when you are sure the owner would agree and it is only a formality, does not count as authoring."
2. **Absolute red lines are deterministic.** They are enforced by gates (hooks, checks, CI), not by prose alone. For everything else, do our best through the why.
3. **A why-following atom.** "State the why" (the existing state-the-why rule) has a sibling: *follow* the why where taking the how literally, or being stuck in a way of doing things without the big picture, blocks the aim. This is the operational core of keep-the-aim / fit-the-means.
4. **Sorting rules by what they protect** (work vs control, from PR #45) is kept only if it adds value once the why is in front, and then in a looser form, never as another rigid layer.

## Inputs to read first

- PR #45 (29 Nov): worked example + rephrasing. Blind review 2026-12-13: NO-SHIP. Findings: the PR #45 comment of 2026-12-13.
- PR #48 (2 Dec): rename to fit-the-means-to-the-aim, rewrite, pre-registered ship check. Not reviewed. It is not dropped: it is the latest text and an input to the redesign.
- The prompt-design skill and makers-toolkit's intrinsic-prompt-design. The latter already says "a rule that must hold every time ... belongs in the check".
- Platform fact (Claude Code docs, plugins/components, read 2026-12-13): plugins cannot ship rules or CLAUDE.md natively; instructions go in skills, and must-hold rules go in hooks. shared-rules works around this with a SessionStart hook that copies the rules into ~/.claude/rules/.

## Open questions for the owner

- Which project holds this work (a new one for this repo, or for Claude configuration in general)?
- Do the existing rules get rewritten into atoms, or do new atoms sit beside them first?
