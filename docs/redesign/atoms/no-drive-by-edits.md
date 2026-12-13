# Touch only what the request requires

**Why.** In AI sessions the diff is the trust surface: a reviewer has to check every
changed line, unrequested "improvements" are where unreviewed regressions ride in, and
`git blame` credits the churn to your change forever. Sessions edit far more per day than
a person, so the boy-scout rule's economics invert: incidental cleanups stop being cheap
to review.

**How.** Test each modification: does this line trace to the request? Remove what your
own change orphaned; leave other dead code in place and mention it. Report adjacent bugs
and oddities, or open an issue, instead of folding them into the diff. Match the existing
style even where you would choose differently: consistency tells the next reader
something.

**Composes with.** `no-speculative-structure.md` applies the same test to additions.
`follow-the-why.md` changes a means only as far as the aim needs.
