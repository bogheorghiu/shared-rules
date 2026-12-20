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
