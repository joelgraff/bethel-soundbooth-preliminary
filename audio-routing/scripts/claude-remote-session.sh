#!/bin/bash
# Keep a Claude Code Remote Control server running for the soundbooth project, so the
# operator can always reach this machine from the Claude app / claude.ai/code — including
# straight after a reboot, before anyone logs in (user lingering), and across GNOME/Sway
# logouts (it does not live in the GUI session).
#
# Run by claude-remote.service inside a tmux session (attach over SSH:
# `tmux -L claude attach -t claude`). New sessions started from the app run in
# ~/soundbooth-project; the project's SessionStart hook injects HANDOFF.md if the previous
# session left one (/handoff).
set -uo pipefail

PROJECT="${CLAUDE_REMOTE_PROJECT:-$HOME/soundbooth-project}"
NAME="${CLAUDE_REMOTE_NAME:-soundbooth}"
MODE="${CLAUDE_REMOTE_PERMISSION_MODE:-auto}"
CLAUDE="${CLAUDE_BIN:-$HOME/.local/bin/claude}"

cd "$PROJECT" || exit 1

# At boot the network may not be up yet; wait (up to ~3 min) for claude.ai to answer.
for _ in $(seq 1 36); do
    curl -s -o /dev/null -m 5 https://claude.ai && break
    echo "waiting for network..."
    sleep 5
done

# --spawn same-dir answers remote-control's one-time "spawn mode" question, which otherwise
# blocks an unattended start (seen 2026-10-08 and again 2026-10-09: service "active" but stuck).
echo "$(date '+%F %T') starting: claude remote-control --name $NAME --permission-mode $MODE --spawn same-dir (in $PROJECT)"
exec "$CLAUDE" remote-control --name "$NAME" --permission-mode "$MODE" --spawn same-dir
