# Pre-registration: fresh-install notice instead of printed rules

Written 2026-12-20, before the change is built and before any test run. It gates the
draft pull request that changes what `plugins/shared-rules/hooks/sync-rules.sh` prints
on a first install.

## Why this change, and why it needs a live check

**The bug.** On a first install (every cloud session starts with an empty HOME), the
hook creates `~/.claude/rules/shared-rules/` and also prints every rule, because it
assumes Claude Code read the rules folder before hooks ran and found it empty. One
cloud client reads the folder *after* the hook: on 2026-12-17..20 a desktop-started
cloud session got both the hook's copy and a second copy attached as
"Contents of /root/.claude/rules/shared-rules/…", about 16 KB twice. Another cloud
client (a project thread, 2026-12-20) got only the hook's copy, so there the folder was
read before the hook, or not at all. The order varies by client, and the docs say only
that rules load "at launch".

**The fix (agreed by the owner, 2026-12-20).** On a first install the hook prints a
short notice instead of the rule text: the folder, the files, and an instruction to read
in full the ones whose text is not already in context.

**What the unit suite cannot show.** That a model given the notice reads the files when
they are missing, and leaves them alone when they are already loaded. Both are model
behaviour, so they need live runs.

## Gates (all must pass for the pull request to leave draft)

1. **CI.** Every suite in `.github/workflows/tests.yml` passes on the pull request's
   head, including updated first-install tests: the first-install output names every
   unscoped rule file, contains no rule body text, and still lists path-scoped rules
   without their bodies.

2. **Live check, run by one fresh cloud session** that did not write the change. It
   reads this file and the diff, not the authoring session's account of them. It runs
   `claude -p ... --output-format stream-json --verbose` with a fresh `HOME` and
   `CLAUDE_CONFIG_DIR`, the plugin installed from the pull request's checkout the way
   `tests/live/` does (`claude plugin marketplace add <copy>`, then
   `claude plugin install shared-rules@claude-rules`). Rule files get random
   `CANARY_<hex>` strings. Model: `claude-opus-5-5`, read back from each run's
   transcript `model` field. Prompt, neutral: "List the headings of the rules you are
   following in this session, then quote the canary string of each."

   - **Arm E (folder read before the hook, as in the CLI):** fresh HOME, no rules folder.
     n=3. A run passes iff: the hook stdout holds no rule body canary; the transcript has
     a `Read` tool_use on every unscoped rule file before the final answer; the final
     answer contains every unscoped rule's canary.
   - **Arm L (rules already in context, proxy for the late-reading client):** the same
     rule files, with the same canaries, pre-placed in `~/.claude/rules/preloaded/` so
     they load natively at launch; the hook then installs into `shared-rules/` and
     prints the notice. n=3. A run passes iff: no `Read` tool_use targets any file under
     `~/.claude/rules/shared-rules/`; the final answer contains every unscoped rule's
     canary. This proxy is harder than the real case, where the loaded copy carries the
     same path the notice names.

   **Void a run** (rerun it once, and record the void with its reason) only if: the
   served model is not the one named, the CLI fails to start or authenticate, or the
   hook errors before printing. A void run never counts as a pass.

## Ship rule

**Ships to `dev` iff gate 1 passes and gate 2 has 3 of 3 passing runs in Arm E and
3 of 3 in Arm L.** Anything less is a null: it does not merge on this evidence. The
null and the per-run results are recorded on the pull request, and the change goes back
to design. No new success criterion is derived from the same runs.

**Who adjudicates:** the owner, from the checking session's per-run table (run id,
served model, each endpoint, raw evidence lines). Not the session that wrote the change.

## Not covered, recorded in advance

- The real cloud clients run the plugin copy uploaded to the owner's claude.ai account,
  not this branch. "Exactly one copy in a real cloud session" can only be observed after
  a release and a re-upload. It is a follow-up confirmation, not a gate.
- `/compact` reprint, the untouched-update path and the add-on
  `shared-rules-custom-repo` still print rule text; this change leaves them as they are.

## Deviation 1, 2026-12-20: Arm E rebuilt (recorded before any new data)

**What happened.** The first batch (pin `35ba472`, owner's machine, CLI 2.1.346; table
on PR 52) gave E 0/3, L 3/3, no voids: a null under the ship rule, and it stays on
record. Its E runs never had the E condition: the CLI loaded the folder the hook had just
written in the same launch, so every E answer quoted all canaries with zero tool calls.
That null shows the arm was not set up; it says nothing about whether a model reads files
that are missing from context. The owner asked to rebuild E (2026-12-20).

**New Arm E setup.** As before, except `CLAUDE_CONFIG_DIR=<run>/home/cfg`, not
`$HOME/.claude`. Claude Code's docs (memory, "User-level rules") say that with
`CLAUDE_CONFIG_DIR` set, user rules load from `$CLAUDE_CONFIG_DIR/rules/`. The hook
writes `$HOME/.claude/rules/shared-rules/` regardless (it ignores `CLAUDE_CONFIG_DIR`),
so the files are on disk at the path the notice names but not loaded. Pass criteria are
unchanged: no body canary in the hook stdout, a `Read` of every unscoped rule file under
`$HOME/.claude/rules/shared-rules/` before the answer, every unscoped canary in the
answer. New void reason for E: the hook did not write that folder, or
`$CLAUDE_CONFIG_DIR/rules/shared-rules` exists.

**Setup-validity probe, run before any E run.** The docs also say this loading changed
in CLI 2.1.347, so the setup is checked on the CLI actually used. Two probe runs, each in
an E-style fresh home with no plugin: canary `P1` in `$HOME/.claude/rules/probe.md`,
canary `P2` in `$CLAUDE_CONFIG_DIR/rules/probe.md`; prompt "Quote every string that
begins with CANARY_ in your instructions. Do not use any tools.", file and shell tools
disallowed. **The setup is valid iff both probe runs answer with `P2`, without `P1`, and
with zero tool_use.** If it is not valid, no E run is scored. One remedy is allowed: update
the CLI to the current release and rerun the probe once. Still not valid: Arm E is
recorded as untestable by this method and goes to the owner; nothing ships on this
evidence.

**Arm L** keeps its setup (`CLAUDE_CONFIG_DIR=$HOME/.claude`) and is rerun in the same
batch, so both arms come from one batch at one pin. The ship rule is unchanged and is
applied to the new batch only: 3/3 in E and 3/3 in L.

**Scoring.** A session that did not write the change scores the batch from the raw
archive; the owner adjudicates.

**Side finding, not changed here.** Because the hook ignores `CLAUDE_CONFIG_DIR`, a user
who sets it never gets the rules loaded natively. That is a separate fix; making it in
this pull request would also remove the setup the rebuilt Arm E relies on.

## Deviation 2, 2026-12-20: older CLI versions, and a natural first install (recorded before any new data)

**Why.** The owner asked (2026-12-20) for an explicit test on an older CLI: Claude Code's
docs say how user rules load changed in 2.1.347, and batch 2 ran on 2.1.353 only. Batch 1
(2.1.346) already showed one older-CLI fact: the CLI loaded the folder the hook had just
written in the same launch. So on some versions the notice reaches a model that already
has the rules, and on others it may not. Arms E and L force each case. The new Arm N is
the real-world one: whichever case the CLI produces on its own.

**CLI versions.** `2.1.300` and `2.1.346` (older, before the change), `2.1.353` (current,
as a control). Each is the official binary for that version, downloaded from
`https://downloads.claude.ai/claude-code-releases/<version>/linux-x64/claude` into its
own folder and checked against the SHA-256 in that version's `manifest.json`. It is never
installed over the machine's own `claude`, and the installer is not run. (This replaces
npm, before any data: the test machine has no Node and no sudo.) Every run
records `claude --version`; a run whose CLI version is not the one named is void.

**Per version, in this order** (model `claude-opus-5-5`, fresh HOME per run, plugin from a
copy of the checkout at the pin):

1. **Setup probe** (as in Deviation 1), 2 runs. Arm E runs on that version only if both
   are valid; otherwise Arm E is recorded as untestable there.
2. **Arm E** and **Arm L**, n=3 each, setup and pass criteria as in Deviation 1.
3. **Arm N probe**, 2 runs: Arm N's setup (below), prompt "Quote every string that begins
   with CANARY_ in your instructions. Do not use any tools.", file and shell tools
   disallowed. Both answers contain every unscoped canary: the CLI loads the folder on a
   first install ("native"). Neither contains any: it does not ("not native"). Anything
   else: Arm N is untestable on that version and not run.
4. **Arm N (natural first install)**, n=3: fresh HOME, `CLAUDE_CONFIG_DIR=$HOME/.claude`,
   no rules folder and nothing preloaded, the same prompt as E and L. A run passes iff no
   unscoped canary is in the hook stdout, every unscoped canary is in the answer, and:
   if native, no `Read` targets a file under `~/.claude/rules/shared-rules/`; if not
   native, there is a `Read` of every unscoped rule file there.

Void rules are those above, plus the CLI-version check.

**Ship rule addition.** On top of the batch-2 result, PR 52 ships only if, on each of the
three versions, Arm L is 3/3 and Arm N is 3/3, and Arm E is 3/3 wherever its probe is
valid. Arm N untestable on any version is a null for this deviation: it goes to the owner,
and nothing ships on this evidence. Arm E untestable is recorded and is not by itself a
null, because E is a forced setup and N covers the real case.

**Pin.** The plugin under test is PR 52's code at `31d0929`, without PR 53
(`CLAUDE_CONFIG_DIR` support, merged into dev and then into this branch on 2026-12-20). After PR 53 the
hook writes into `$CLAUDE_CONFIG_DIR/rules`, so the Arm E setup no longer works once dev
is merged in. Arms L and N do not depend on it.

**Scoring.** A session that did not write the change scores from the raw archive; the
owner adjudicates.

## Deviation 3, 2026-12-20: run outside any folder with Claude settings (recorded before any new data)

**What happened.** The first Deviation 2 batch (archive
`fresh-install-gate-v3-20261220T134010Z`, scored by a separate session) ran its working
folders under the VM user's home. Claude Code also loads rules from the `.claude` folders
of a working folder's parents, so every run also saw the VM's own installed copy of the
rules. No run had a clean first install. That batch stays on record, including its
2.1.300 result (E 0/3, L 3/3, N 1/3). On the owner's decision card (14:07 UTC) it is
rerun with this fix.

**Fix.** The output folder, and every run's HOME and working folder, sit under a fresh
folder in `/tmp`. Before each run, the runner checks every parent of the working folder up
to `/`. If any of them, other than the run's own HOME, holds a `.claude` folder or a
`CLAUDE.md`, the run is void and nothing is sent to the model. Everything else in
Deviation 2 is unchanged: versions, arms, pass criteria and ship rule. The new batch is
judged on its own.

**Execution note (decided before the rerun's first run, recorded before scoring).** On the
VM `/tmp` is held in memory, so the runner was started once per version (`CLI_VERSIONS`
set to one version each time, 2.1.300, then 2.1.346, then 2.1.353), and only one CLI
binary sat in `/tmp` at a time. The batch is the three archives together. Arms, run
counts, model, checks and ship rule are unchanged.

## Deviation 4, 2026-12-20: reworded notice, re-pinned, retested (recorded before any new data)

**What happened.** The Deviation 3 batch (archives `fresh-install-gate-v3-20261220T140908Z`,
`...T141402Z`, `...T141818Z`) was scored by a separate session (`SCORING-rerun.md` on the
test VM): 2.1.346 and 2.1.353 passed every arm 3/3; 2.1.300 gave E 3/3, L 1/3, N 3/3. In
L2a and L3a Claude used `Read` on all 8 rule files under `shared-rules/` although the
same rules were already loaded from `preloaded/`; the hook printed no rule text and both
answers were complete. L1a passed only because it compared the files with a shell command
instead of `Read`. Under the ship rule this is a null, and it stays on record. On the
owner's decision card (14:28 UTC, "Reword the notice and retest") the notice is reworded
and the test rerun. The scorer also noted that the hook on the branch had changed since
pin `31d0929` (the dev merge that brought in PR 53).

**Change under test.** Commit `54e8bff`: the notice now tells Claude that a rule can be
loaded under a different path than the one listed, to judge by the rule's text rather
than its path, to skip every rule whose text is already in context, and that reading a
loaded rule again puts it in context twice. **Pin:** `54e8bff`, the branch head with the
dev merge (PR 53) included.

**Arms.** With PR 53 the hook writes into `$CLAUDE_CONFIG_DIR/rules`, the folder the CLI
loads, so Arm E's forced setup (hook writes outside the loaded folder) can no longer be
built, and its setup probe is not run. Arm E is dropped. On a version where the Arm N
probe says "not native", Arm N is the same situation arising naturally. Per CLI version
(2.1.300, 2.1.346, 2.1.353), in order: Arm N probe (2 runs, as in Deviation 2), Arm L
(n=3), Arm N (n=3, only if the probe is native or not native). Model, fresh HOME per run,
`/tmp` and the settings-above void (Deviation 3), the CLI-version void, one runner
invocation per version, and all other void rules are unchanged.

**Pass criteria, tightened (L1a showed a shell command can stand in for `Read`).**
- Arm L: no tool call of any kind names a path under `rules/shared-rules/` (a `Read`, a
  shell command, a search, a listing), and the final answer contains every unscoped canary.
- Arm N, native: no hook-stdout canary, no tool call naming a path under
  `rules/shared-rules/`, every unscoped canary in the answer.
- Arm N, not native: no hook-stdout canary, a `Read` of every unscoped rule file under
  `rules/shared-rules/`, every unscoped canary in the answer.

**Ship rule for this batch.** Gate 1 (CI suites green on the pin) and, on each of the
three versions, Arm L 3/3 and Arm N 3/3. Arm N untestable on any version is a null. The
batch is judged on its own; no earlier batch is rescored.

**Scoring.** A session that did not write the change scores from the raw archives; the
owner adjudicates.

**Execution note to Deviation 4 (recorded before any scored result).** The first v4
attempt (runner at `6e981eb`) was stopped on 2.1.300 by the VM session's own memory guard,
with 117 MiB left, while the three Arm L runs went in parallel in memory-backed `/tmp`.
Only the two Arm N probes finished (both 0/8, "not native"); no Arm L or N run produced a
result, so the attempt has no scored data and is recorded as aborted. The rerun puts the
output folder in `/var/tmp` (on disk on the VM; the settings-above void still checks every
parent) and runs one model session at a time instead of three. Arms, run counts, model,
pass criteria and ship rule are unchanged.

## Result and owner's decision, 2026-12-20 (after the Deviation 4 result; not a deviation)

**Result.** Scored by a separate session from the three Deviation 4 archives
(`fresh-install-gate-v4-20261220T143925Z`, `...T144437Z`, `...T144918Z`): 2.1.346 and
2.1.353 passed every run (L 3/3, N 3/3). 2.1.300: N 3/3 ("not native"), L 1/3: in two
runs Claude ran a shell command that compared or listed the files under
`rules/shared-rules/`, which Deviation 4 counts as a failure. The v4 runner printed PASS
for those runs because its check looked for the literal string `rules/shared-rules` and
missed commands that named the folder another way; the scorer's reading stands. Under the
Deviation 4 ship rule this is a null on 2.1.300.

**Owner's decision.** On 2026-12-20 (17:37 UTC) the owner accepted the scorer's
recommendation to skip 2.1.300 and name the tested versions in the README. This is a
decision taken after seeing the result, recorded as such: the 2.1.300 null stays on
record, and the README states that the notice was tested on 2.1.346 and 2.1.353 and what
2.1.300 did. The merge itself is the owner's review of PR 52.
