#!/usr/bin/env python3
"""Pop up GNOME's own 'change password' dialog for the Login keyring.

Why: the booth autologins, so nothing can supply the keyring password at login and it stays
locked: every app that wants a secret (Vivaldi's keystore check, Spotify, gh, ...) makes GNOME
ask for the system password, and Vivaldi marks its profile unusable. Setting the Login
keyring's password to EMPTY lets autologin unlock it silently. The secrets are then stored
unencrypted in ~/.local/share/keyrings/login.keyring (mode 0600, soundbooth only) - the usual
trade-off for an autologin kiosk PC.

This only asks gnome-keyring to show its standard dialog (the same as Passwords and Keys ->
Login -> Change Password); the passwords are typed into that dialog, never into this script.
Enter the current password, leave the new password empty, confirm.
"""
import sys
import dbus
import dbus.mainloop.glib
from gi.repository import GLib

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
svc = bus.get_object("org.freedesktop.secrets", "/org/freedesktop/secrets")
internal = dbus.Interface(svc, "org.gnome.keyring.InternalUnsupportedGuiltRiddenInterface")
prompt_path = internal.ChangeWithPrompt(dbus.ObjectPath("/org/freedesktop/secrets/collection/login"))
loop = GLib.MainLoop()
result = {}


def completed(dismissed, _result):
    result["dismissed"] = bool(dismissed)
    loop.quit()


bus.add_signal_receiver(completed, signal_name="Completed",
                        dbus_interface="org.freedesktop.Secret.Prompt", path=str(prompt_path))
prompt = dbus.Interface(bus.get_object("org.freedesktop.secrets", prompt_path),
                        "org.freedesktop.Secret.Prompt")
prompt.Prompt("")
GLib.timeout_add_seconds(300, loop.quit)
loop.run()
if result.get("dismissed") is None:
    print("timed out waiting for the dialog")
    sys.exit(1)
print("cancelled" if result["dismissed"] else "password change completed")
sys.exit(1 if result["dismissed"] else 0)
