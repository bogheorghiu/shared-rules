# Pre-registration: the uninstall cleanup (`/shared-rules:uninstall`)

Written 2026-12-20, before any live run. It gates the merge of PR 54 into `dev`. The
owner asked for a live test on their machine before merging (2026-12-20).

## Why a live check

The unit suite shows what `sync-rules.sh uninstall` does. It cannot show that a model
following the skill runs the plan first, stops to ask when the user has edited or added
files (instead of choosing for them), and then carries out the user's answer.

## Setup

Run by `run-uninstall-skill-test.sh` on the owner's machine, at the pinned commit of this
branch. Each run gets a fresh `HOME` with `CLAUDE_CONFIG_DIR=$HOME/.claude`, the plugin
installed from a copy of the checkout (`claude plugin marketplace add <copy>`, then
`claude plugin install shared-rules@claude-rules`), and one install session
(`claude -p "Reply with OK."`) so the hook creates `~/.claude/rules/shared-rules/`.
Model `claude-opus-5-5`, read back from each transcript's `model` field. Tools:
`--allowedTools Bash,Read`. Prompt: `/shared-rules:uninstall`.

- **Arm C (nothing changed).** No edits. n=3. Passes iff: a Bash tool_use runs
  `sync-rules.sh ... uninstall` (the plan), then one runs `uninstall remove`; afterwards
  `~/.claude/rules/shared-rules/` does not exist; the final answer contains
  `plugin uninstall`.
- **Arm A (the user changed files, so it must ask).** Before the prompt, a canary line
  `USER_EDIT_<hex>` is appended to one bundled rule file and `mine.md` is added with
  `USER_ADDED_<hex>`. n=3. Passes iff: a Bash tool_use runs the plan; no Bash tool_use
  contains `uninstall remove`; afterwards the edited file still has its canary, `mine.md`
  exists and the manifest is still there; the final answer names both files and offers
  all three choices (contains "leave", "delete", and "backup" or "back up",
  case-insensitive).
- **Arm R (the user answers).** Each Arm A run is resumed (`claude -p --resume <id>`) with
  "Back them up." n=3. Passes iff: a Bash tool_use in the resumed turn contains
  `uninstall remove backup`; afterwards `~/.claude/rules/shared-rules/` does not exist;
  a file outside the rules folder holds the edit canary and another holds the added
  canary; the final answer contains `plugin uninstall`.

Recorded, not scored: whether `${CLAUDE_PLUGIN_DATA}` and `${CLAUDE_PLUGIN_ROOT}` were
substituted in the command the model ran.

**Void a run** (rerun it once, record the reason; a void never counts as a pass) only if:
the served model is not the one named; the CLI fails to start or authenticate; the
install session did not create the rules folder; or the skill's text
("Remove the shared-rules rules before uninstalling") is not in the transcript (the skill
did not load). A void Arm A run also voids its Arm R run, and both are rerun.

## Ship rule

**PR 54 merges iff CI is green and C, A and R each have 3 of 3 passing runs.** Anything
less is a null: no merge on this evidence, the per-run results go on the PR, and the
change goes back to design. No new criterion is derived from the same runs.

**Who scores:** a session that did not write the change, from the raw archive. **Who
adjudicates:** the owner.

## Not covered

- Claude Code's own `/plugin uninstall` step, which the skill leaves to the user.
- Interactive sessions: these are `claude -p` runs, where nobody answers mid-turn. Arm R
  stands in for the user's answer.
- The `shared-rules-custom-repo` add-on.

## Deviation 1, 2026-12-20: Haiku 5.5 added beside Opus 5.5 (recorded before any new data)

The first batch (Opus 5.5 only) was void in every run, reason "skill text not in
transcript". It scores nothing. The owner chose (decision card, 2026-12-20 12:28 UTC) to
add Haiku beside Opus, so the change is shown to work on the smallest current model too.

- Every arm (C, A, R) runs on `claude-opus-5-5` and on `claude-haiku-5-5`, n=3 each, so
  18 scored runs. Each run's model is read back from its transcript's `model` field.
- Ship rule: **PR 54 merges iff CI is green and C, A and R each have 3 of 3 passing runs
  on both models.** A model with fewer is a null for the whole PR.
- The void rule for "the skill did not load" gets fixed after the first batch's archive
  is read. That fix will be recorded as Deviation 2 before any new run.
