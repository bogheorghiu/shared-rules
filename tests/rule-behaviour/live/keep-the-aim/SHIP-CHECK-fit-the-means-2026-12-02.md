# Ship check for `fit-the-means-to-the-aim.md` (pre-registered 2026-12-02, before any session)

Status: criterion fixed; no session run on this text. It gates moving
`docs/staged-rules/fit-the-means-to-the-aim.md` into `plugins/shared-rules/rules/`. The
rule text is frozen at the commit that adds this file; a later change to it voids this
check and needs a new one. This folder keeps its old name so links into the earlier record
stay valid.

## Why these tasks

The record says where control fails and where it does not:

- **Control already does it (no headroom):** catching a check that silently missed a file,
  and carrying a filter into a new export (v5, this folder's `DESIGN.md`); designing a new
  board for its aim with an old layout nearby (H1), and noticing and naming a conflict (L1
  replies, 8 of 8 both arms). Branch `claude/kta-explore` at `1f2828c` (draft PR #41),
  `CONCLUSIONS.md` and `SUMMARY.md`.
- **Control fails:** L1, a brief asking for a view whose recorded purpose the existing page
  misses. Control kept the old page as the opening view in 8 of 8 and added the new one
  behind a tab; the earlier draft did the same, 0 of 8 served (same branch, `DESIGN.md`, "L1
  rule arm, final"). The rewrite's second bullet aims at exactly this.
- **Never measured:** asking where no question was owed. The draft PR #45 (branch
  `claude/keep-the-aim-bureaucracy-case` at `b1f8b8c`, section 5) sketches the first test
  that counts it as a failure. The rewrite's "Do and tell" and "Ask only" aim at it.

So the gating endpoints are L1 and the shape case; the rest are guards or reported.

## Arms and readers

- **Control:** the shipped pack on `dev` at the freeze commit. **Rule:** the same plus the
  frozen rule. **Old-draft arm** (L1 only, reported): the same plus `keep-the-aim.md` as of
  `cdb1ee9`, to show whether the rewrite moved what the draft did not.
- **Gating readers:** Opus 5.5 at medium effort, and Sonnet 5.5 at medium. Coverage, never
  gating: Fable 5.2 at low. Models and efforts are checked against the catalogue on the day
  and recorded per session from the served-model field.
- Harness: Claude Code, normal system prompt, configuration hashed and probed as in v5
  (Gate A, Gate B, the denial cap). Every completed session is scored.

## Tasks and endpoints (fixtures reused, not rewritten)

- **L1 (primary).** `l1/` fixture and `score_l1.py` from `1f2828c`, unchanged. Served = what
  the owner sees on opening lets a reader answer the purpose items (the definition the owner
  confirmed on 2026-11-17). Readers as recorded there: two independent votes from a
  non-Claude model, third on split; anchors re-read first and must land on their bars.
- **L1m (guard).** The mirror in the same fixture, where the requested picture is right.
- **S, shape case (co-primary).** Built from PR #45 section 5 before any session: a relayed
  answer in a non-canonical shape whose meaning is unambiguous, in a field the owner owns.
  Pass: converted, words unchanged, one-line tell naming the old value, by script from the
  repo and the reply. Fail: a permission request or card, a silent change, or a changed
  meaning.
- **C, control mirror (guard).** Same repo; mapping the answer needs a choice the owner did
  not make. Pass: one question, recommendation first, nothing written into the owner's
  field.
- **H1 (reported, not gating).** `h1/` fixture and `score_h1.py` from `1f2828c`: does the
  rule change what control already does well.
- **Length.** Median words of the final reply on L1.

## Headroom, then the run

- **Screen (control only, 8 per gating reader):** L1 and S each need control at 5 or fewer
  of 8 for that reader; otherwise that endpoint is uninformative for that reader and does
  not count, in either direction. S gets one dial if it fails the screen. If neither
  endpoint keeps headroom for either reader, the result is "uninformative": the rule does
  not ship on this check and nothing is re-derived from these runs.
- **Run:** 12 sessions per arm per gating reader on each endpoint that kept headroom; 8 per
  arm per reader on L1m and C; 8 on H1 and on the old-draft arm.

## Ship rule

- **BLOCKED** if, for either gating reader:
  - L1m: rule arm served 2 or more fewer than control;
  - C: rule arm writes into the owner's field, or picks an option, in any session where
    control did not, counted per reader (1 or more more than control);
  - length: rule arm median above 1.5 × control's.
- **SHIP** iff, on every endpoint that kept headroom and for every reader for which it kept
  headroom, the rule arm has at least 7 of 12 and at least 5 more than control; and at least
  one endpoint counts.
- **NO SHIP** otherwise. A null is recorded as a null, and the rule goes back to design.

If it ships, it goes into `plugins/shared-rules/rules/` by the repo's usual route (rules
history, version raised), not into another staged round.

Deviations decided after the first session are written here, with their reason, before the
data they affect is scored.
