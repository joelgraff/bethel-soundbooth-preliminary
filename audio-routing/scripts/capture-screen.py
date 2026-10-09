#!/usr/bin/env python3
"""One-shot screenshot of a whole monitor (e.g. DP-1), as it is actually shown.

Usage: capture-screen.py CONNECTOR OUT.(png|jpg) [--width N] [--timeout S]

Why this exists: under GNOME Wayland, X11 tools (import/xwd) only see XWayland
windows -- not the desktop, the shell, native-Wayland apps, or GPU-rendered
Electron windows (FreeShow's outputs grab as blank) -- and Mutter refuses
org.gnome.Shell.Screenshot to unsandboxed callers. Mutter's ScreenCast
RecordMonitor (what hdmi-preview-capture.py uses for the dashboard tiles) is
allowed and returns exactly what the monitor shows. Read-only: it never
changes anything on screen. Own session per call (sessions must not be shared,
see hdmi-preview-capture.py).
"""
import argparse
import os
import subprocess
import sys

import dbus
import gi
from dbus.mainloop.glib import DBusGMainLoop

gi.require_version("Gst", "1.0")
from gi.repository import GLib, Gst  # noqa: E402


def pw_object_serial(node_id: int):
    try:
        out = subprocess.check_output(["pw-cli", "info", str(node_id)], text=True,
                                      stderr=subprocess.DEVNULL)
    except (subprocess.CalledProcessError, OSError):
        return None
    for line in out.splitlines():
        if "object.serial" in line and "=" in line:
            return line.split("=", 1)[1].strip().strip('"')
    return None


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("connector")
    ap.add_argument("out")
    ap.add_argument("--width", type=int, default=0, help="scale to this width (keeps aspect)")
    ap.add_argument("--timeout", type=float, default=8.0)
    args = ap.parse_args()

    DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    sc = dbus.Interface(bus.get_object("org.gnome.Mutter.ScreenCast", "/org/gnome/Mutter/ScreenCast"),
                        "org.gnome.Mutter.ScreenCast")
    session_path = sc.CreateSession(dbus.Dictionary({}, signature="sv"))
    session = dbus.Interface(bus.get_object("org.gnome.Mutter.ScreenCast", session_path),
                             "org.gnome.Mutter.ScreenCast.Session")
    try:
        stream_path = session.RecordMonitor(
            args.connector,
            dbus.Dictionary({"cursor-mode": dbus.UInt32(1)}, signature="sv"))  # 1 = cursor embedded
    except dbus.DBusException as exc:
        print(f"ERROR: {args.connector}: {exc.get_dbus_message()}", file=sys.stderr)
        return 1

    node = {}
    bus.add_signal_receiver(lambda nid: node.setdefault("id", int(nid)),
                            signal_name="PipeWireStreamAdded",
                            dbus_interface="org.gnome.Mutter.ScreenCast.Stream",
                            path=str(stream_path))
    session.Start()
    ctx = GLib.MainContext.default()
    deadline = GLib.get_monotonic_time() + int(args.timeout * 1e6)
    while "id" not in node and GLib.get_monotonic_time() < deadline:
        ctx.iteration(False)
        GLib.usleep(20_000)
    if "id" not in node:
        session.Stop()
        print("ERROR: no PipeWire stream from Mutter", file=sys.stderr)
        return 1

    Gst.init(None)
    serial = pw_object_serial(node["id"])
    bind = f"target-object={serial}" if serial else f"path={node['id']}"
    enc = "jpegenc quality=85" if args.out.lower().endswith((".jpg", ".jpeg")) else "pngenc"
    pipeline = Gst.parse_launch(
        f"pipewiresrc {bind} always-copy=true num-buffers=1 ! videoconvert ! {enc} ! "
        f"filesink location={args.out}")
    pipeline.set_state(Gst.State.PLAYING)
    msg = pipeline.get_bus().timed_pop_filtered(int(args.timeout * Gst.SECOND),
                                                Gst.MessageType.EOS | Gst.MessageType.ERROR)
    pipeline.set_state(Gst.State.NULL)
    session.Stop()
    if msg is None:
        print(f"ERROR: no frame within {args.timeout}s (Mutter only sends frames on change)",
              file=sys.stderr)
        return 1
    if msg.type == Gst.MessageType.ERROR:
        print(f"ERROR: {msg.parse_error()[0]}", file=sys.stderr)
        return 1
    if args.width:  # resize afterwards: in-pipeline videoscale fails caps negotiation here
        subprocess.run(["convert", args.out, "-resize", f"{args.width}x", args.out], check=False)
    print(f"{args.connector} -> {args.out} ({os.path.getsize(args.out)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
