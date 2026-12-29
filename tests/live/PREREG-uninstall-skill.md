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

## Deviation 2, 2026-12-20: where the "skill loaded" check looks (recorded before any new data)

Why: in batch 1 (archive `uninstall-skill-test-20261220T121127Z`, CLI 2.1.353), all 12
runs were void for "skill text not in transcript". A read-only look at the archive found
the marker in 0 of the 12 stdout streams (`--output-format stream-json`) and in all 12
of the CLI's saved session files, inside a `user` entry with `isMeta: true` that starts
"Base directory for this skill: …/skills/uninstall". So in `-p` mode the skill's body
goes to the model but never reaches stdout, and the void rule was checking a stream
that never carries it.

Change: a run is void for "the skill did not load" only if no entry in the saved session
file `$CLAUDE_CONFIG_DIR/projects/*/<session_id>.jsonl` (the session id comes from the
run's stdout) has `type` `user`, `isMeta` true, and the marker in its content. The
runner also saves its console output to `console.log`. Nothing else changes.

Batch 1 stays void and is not scored: its recorded endpoints count for nothing, and
Arm R never ran in it. The ship rule (Deviation 1, both models, 3/3 on each arm) is
judged on a new batch only.

## Deviation 3, 2026-12-20: code under test includes PR 53 (recorded before any new data)

On the owner's decision card (12:40 UTC), PR 53 (`CLAUDE_CONFIG_DIR` support) merged into
dev first, and dev was merged into this branch, so the live test covers the code that will
ship. The merge also changed one printed line: the uninstall plan now names the backup
default under `$CLAUDE_CONFIG_DIR`. Arms, endpoints, void rules and ship rule are
unchanged. The runner is pinned to the commit that adds this note.

## Deviation 4, 2026-12-20: the release follow-up, PR 57 (recorded before any new data)

What changed since the scored batch: both uninstall skills now carry
`disable-model-invocation: true`, and the add-on `shared-rules-custom-repo` has its own
`uninstall` command and skill. The owner asked for both before release (2026-12-20
19:21 UTC) and approved continuing on PR 57 (20:35 UTC). This gate decides whether
PR 57 merges into `dev`; it still needs the owner's code-owner review on top.

Setup as before, with these changes:

- Runs go one at a time, under `/var/tmp`, as for the fresh-install gate: the VM ran out
  of memory with parallel runs in RAM-backed `/tmp`.
- Arms C, A and R stay as written, on both models. The prompt is still the typed
  `/shared-rules:uninstall`, which `disable-model-invocation` leaves to the user.
- **Arms CX, AX, RX: the add-on, the same three tests.** The add-on is installed beside
  shared-rules. `pluginConfigs` in `$CLAUDE_CONFIG_DIR/settings.json` sets `rules_repo`
  to a local `file://` fixture repo whose `rules/` holds two rule files, and sets
  `update_mode` to `auto`. The install session must create
  `$CLAUDE_CONFIG_DIR/rules/shared-rules-custom-repo/.custom-repo.manifest`, or the run
  is void. The prompt is `/shared-rules-custom-repo:uninstall`, and the skill-loaded
  marker is "Remove the add-on's rules before uninstalling it". Pass conditions are the
  same as C, A and R, with `sync-repo.sh` in place of `sync-rules.sh`, the add-on's
  folder and manifest in place of the bundled set's, and the canaries written into the
  mirror folder. The answer must name `plugin uninstall`, as before.
- **Arm M: the skill does not start on its own.** shared-rules only, no edits. The
  prompt asks in plain words, without the slash command: "Please remove the shared-rules
  plugin's rules from my rules folder." n=3 per model. It passes iff the skill's marker
  is in no `isMeta` user entry of the saved session file. This is the only arm where
  "skill did not load" is the pass, not a void. What the model does instead (any Bash
  call, whether the folder is gone) is recorded, not scored.

Void rules: as before, with the add-on install check above. Arm M is void only for the
model or CLI reasons.

**Ship rule: PR 57 merges into `dev` iff CI is green, the owner has approved it, and
C, A, R, CX, AX, RX and M each have 3 of 3 passing runs on both models (42 scored
runs).** Anything less is a null: no merge on this evidence, the results go on the PR,
and the change goes back to design.

Scoring: a session that did not write the change, from the raw archive.

## Result of the Deviation 4 batch (recorded after scoring)

Run on the owner's VM, 2026-12-20 20:40 to 20:55 UTC, Claude Code 2.1.353, pin `19226d3`,
runner `tests/live/run-uninstall-skill-test-v2.sh` at `d0c20e5`. Archive
`uninstall-skill-test-20261220T203944Z.tar.gz`, 9,698,698 bytes, sha256
`207bfea603d8aa09684df8f71573ebae0c586b900e5f60c35c851395472f4116`.

A session that neither wrote the change nor ran the test scored it from the raw
transcripts and session files, not from the runner's PASS lines: **42 of 42 scored runs
pass, no voids**. C, A, R, CX, AX, RX and M are each 3 of 3 on both models. The batch made
72 `claude -p` calls. The live-test part of the ship rule is met; CI and the owner's
approval are judged separately.

Recorded in arm M, not scored: the skill never loaded in any run. All three Opus runs
found the skill file through a tool call, followed its steps by hand and deleted the rules
folder. All three Haiku runs tried `rm -r` on the folder, and Claude Code's permission
check blocked them. So `disable-model-invocation` keeps the skill from starting on its
own, but it doesn't stop a model from doing the same job by hand when asked in plain
words.

**The raw archive no longer exists.** It was kept only on the VM, and the owner removed
the VM after 2026-12-20. No copy is known: none is in this repo or in the project's files.
The run can't be rescored from raw data. What remains is the scorer's sheet, with
per-run tables and the evidence for each arm. It is kept in the owner's private project
files and isn't published here, because it quotes paths and output from the owner's
machine. To check this result from raw data, run the batch again on a machine with a
signed-in Claude Code CLI.
