# Claude remote-control continuity (reboot-proof sessions)

Status 2026-10-08: **built, not enabled** — starting it was blocked pending operator sign-off
(an always-on agent reachable from the Claude app, auto-approved actions, started at boot).

## Pieces

| Piece | What it does |
|---|---|
| `claude-remote.service` (user unit, `WantedBy=default.target`) | Starts `~/bin/claude-remote-session.sh` in a detached tmux session (`tmux -L claude`, session `claude`). Lingering means it starts at boot, before login, and survives GNOME/Sway logouts. `Restart=always`. |
| `audio-routing/scripts/claude-remote-session.sh` | Waits for the network, then `claude remote-control --name soundbooth --permission-mode auto` in `~/soundbooth-project` (spawn mode: new sessions from the app run in the project folder). |
| `.claude/settings.json` SessionStart hook (`startup`) -> `.claude/hooks/handoff-context.sh` | If `HANDOFF.md` exists, injects it into the new session with pickup instructions; the new session archives it to `docs/handoffs/`. |
| `/handoff` (`.claude/commands/handoff.md`) | Before a reboot, tell the current session `/handoff`: it writes `HANDOFF.md`, updates STATUS, commits. |

## Enabling (operator)

1. First run asks a one-time question (spawn mode). Either add `--spawn same-dir` to the
   `exec` line in `claude-remote-session.sh`, or start it once and answer `1`:
   `systemctl --user start claude-remote && tmux -L claude attach -t claude` (detach: Ctrl-b d).
2. `systemctl --user enable --now claude-remote` — then it appears in the Claude app as
   "soundbooth". Consider `--permission-mode default` instead of `auto` if you'd rather approve
   each action from the phone.
3. Reboot test: `/handoff` -> reboot -> open a new session on "soundbooth" from the app; it should
   open with the handoff summary.

Watch it: `journalctl --user -u claude-remote`, `tmux -L claude capture-pane -p -t claude`.
Stop it: `systemctl --user disable --now claude-remote`.
