---
description: Write HANDOFF.md so the next session (after a reboot or restart) can pick up where this one left off
---
Write `HANDOFF.md` at the project root for the next Claude session. A SessionStart hook
injects it into the next session automatically, which then archives it.

Keep it short and concrete — the reader has none of this conversation:
1. **Why the handoff** (reboot, session switch, …) and the time.
2. **In progress right now** — what was being done, exact state, anything half-applied.
3. **Next steps**, in order, with commands/paths where useful.
4. **Waiting on the operator** (things needing sudo, physical access, decisions).
5. **Cautions** — live-service risks, things not to touch, unverified assumptions.
6. **Pointers** — relevant STATUS.md sections, docs, commits (`git log --oneline -5`).

Also make sure STATUS.md reflects reality, then commit HANDOFF.md together with any
uncommitted work the operator has approved (ask if unsure). $ARGUMENTS
