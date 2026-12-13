# Reuse before writing new code

**Why.** For a session, writing a helper is cheaper than searching, so it duplicates what
the codebase, the standard library or an installed dependency already does. The copy
drifts from the original, grows its own bugs, and doubles what the next reader must
understand.

**How.** Take the first rung that fully works: the codebase's own helper, used the way
the surrounding code uses it; the standard library or platform, unless the project has a
house version; a dependency already installed; only then the least new code. A new
dependency for a few lines fails. Be lazy about the solution, never about the change:
find the callers, test, fixture and config it must reach, and fix a shared root cause
once: a short diff that leaves a caller broken is incomplete. In a pre-registered 60-run
test, the only failure was a change that missed a second place it had to reach
([findings](https://github.com/bogheorghiu/ex-cog-dev/blob/main/docs/integration/ponytail-ab-findings-2026-10-15.md)).

**Lineage.** The ladder is adapted from the `ponytail` plugin's ruleset
([DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail), MIT). The
anti-pattern is Not Invented Here.

**Composes with.** `no-speculative-structure.md` decides whether to build at all.
