# Judge delegated work by its artifacts, not its self-report

**Why.** An agent's account of what it did is generated text, not a log. It can be
confidently and specifically wrong about its own history, and it arrives shaped as a
conclusion, so it spreads unchallenged. Observed: a delegated agent claimed it had
finished before the resume that unstuck it; the transcript timestamps showed every edit
ran after.

**How.** When a subagent, headless run or orchestrator reports back, check the files: do
the claimed changes exist, exactly once, with times that fit the claimed sequence? Check
the transcript: tool calls and their timestamps are the record, and a mid-run transcript
can lag, so recheck before concluding either way. Check the model each turn actually ran
on, not the one requested. If you relayed a self-report that the artifacts contradict,
correct it.

**Composes with.** `falsification-station-per-handoff.md` is the general seam atom.
`preregister-ship-decision.md` measures its endpoints this way.
