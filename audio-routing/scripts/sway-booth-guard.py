#!/usr/bin/env python3
"""Sway counterpart of display-layout-guard: keep the cockpit widgets where they belong.

Seen 2026-10-09 (first ATEM unplug under Sway): when DP-2 vanished, Sway re-placed the sticky
floating widgets relative to the changed layout and both ended up off every screen
(x ~ 9600 and ~ 11300). Everything else (tiles, fullscreen outputs, parked workspaces) is
handled by the Sway config itself.

Listens to Sway's IPC: on any output change, and when a widget window (re)appears, it waits for
things to settle and moves the widgets back to their fixed spots on DP-1. Started once by the
Sway config (`exec`); a lock file keeps it to one instance per session.

  sway-booth-guard.py           run the guard
  sway-booth-guard.py --once    fix the widget positions now and exit
"""
import fcntl
import os
import sys
import threading

import i3ipc

# class -> (x, y) on DP-1, same coordinates as the launchers and the Sway for_window rules
WIDGETS = {
    "SoundboothWidgetCamera": (2512, 28),
    "SoundboothWidgetLivestream": (2980, 28),
    "SoundboothWidgetHealth": (2512, 796),
    "SoundboothWidgetServices": (2980, 936),
}
SETTLE_S = 2.0


def log(msg):
    print(f"sway-booth-guard: {msg}", flush=True)


def fix_widgets(conn):
    for con in conn.get_tree().descendants():
        cls = con.window_class or ""
        if cls in WIDGETS:
            x, y = WIDGETS[cls]
            if (con.rect.x, con.rect.y) != (x, y):
                conn.command(f'[con_id={con.id}] move absolute position {x} {y}')
                log(f"{cls} was at {con.rect.x},{con.rect.y} -> {x},{y}")


def main():
    conn = i3ipc.Connection()
    if "--once" in sys.argv:
        fix_widgets(conn)
        return 0

    lock_path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "sway-booth-guard.lock")
    lock = open(lock_path, "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        log("already running")
        return 0

    timer = {"t": None}

    def schedule(*_args):
        # Output changes arrive in bursts; act once they settle, on a fresh connection.
        if timer["t"]:
            timer["t"].cancel()
        timer["t"] = threading.Timer(SETTLE_S, lambda: fix_widgets(i3ipc.Connection()))
        timer["t"].start()

    def on_window(_conn, event):
        if (event.container.window_class or "") in WIDGETS:
            schedule()

    conn.on(i3ipc.Event.OUTPUT, schedule)
    conn.on(i3ipc.Event.WINDOW_NEW, on_window)
    conn.on(i3ipc.Event.WINDOW_MOVE, on_window)
    conn.on(i3ipc.Event.WINDOW_FLOATING, on_window)
    log("watching outputs and widget windows")
    schedule()
    conn.main()
    return 0


if __name__ == "__main__":
    sys.exit(main())
