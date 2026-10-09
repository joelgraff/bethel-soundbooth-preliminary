#!/bin/bash
# SessionStart hook: if HANDOFF.md exists at the project root, inject it into the
# new session's context so work continues after a reboot / session restart.
# Written by the outgoing session (/handoff); archived by the incoming one.
f="${CLAUDE_PROJECT_DIR:-$(pwd)}/HANDOFF.md"
[[ -s "$f" ]] || exit 0
python3 -I - "$f" <<'PY'
import json, sys, os, time
path = sys.argv[1]
body = open(path, encoding="utf-8", errors="replace").read()
age_h = (time.time() - os.path.getmtime(path)) / 3600
note = (
    "A handoff from the previous Claude session is waiting (HANDOFF.md, written "
    f"{age_h:.1f} h ago). Read it as the starting point: tell the operator in two or three "
    "lines what was in progress and what you will do next, verify anything time-sensitive "
    "against the live system before acting, then archive it with "
    "`git mv HANDOFF.md docs/handoffs/$(date +%Y%m%d-%H%M)-handoff.md` (mkdir -p first) so "
    "it is not injected again.\n\n--- HANDOFF.md ---\n" + body
)
print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": note}}))
PY
