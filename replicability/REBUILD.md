# Rebuild from Fresh Ubuntu

This document (together with the `provision/` scripts) lets you recreate the soundbooth computer.

> **First choice: restore the disk image, not this guide.** If a current image of the booth disk exists
> (continuity plan, section 8), swapping or restoring it gets a Sunday back in under an hour. Rebuilding
> from this guide takes days. Use this guide when there is no image, or to build a new machine.

## 1. Fresh OS
- Install **Ubuntu Desktop 26.04 LTS** (the booth runs 26.04.1; check `/etc/os-release` on the old box
  or `SYSTEM-STATE.md` if that changes).
- During install create user `soundbooth`.
- Add the third-party apt sources the package list needs **before** step 3: Tailscale, Spotify,
  Vivaldi, VS Code (each vendor's Ubuntu instructions; the old box had them in
  `/etc/apt/sources.list.d/`). FreeShow is a downloaded `.deb` (1.6.4), installed by hand.
- After first boot, update:
  ```
  sudo apt update && sudo apt full-upgrade -y
  ```

## 2. Get the project
Copy the entire `soundbooth-project/` directory from backup / external drive / git clone.

Recommended final location on the machine:
`/home/soundbooth/soundbooth-project/`

## 3. Run provision
```
cd soundbooth-project/replicability/provision
./install.sh
```

This installs the apt and snap packages and lists any that failed (normally a missing third-party
source). It does not enable any services; step 6 does.

Then apply the root-level settings (GDM autologin, journald cap, PreSonus USB power rule, PreSonus
USB reset helper + its sudo grant, apport off, lingering):
```
sudo replicability/provision/root-setup.sh
replicability/provision/root-setup.sh --check     # read-only; also safe on a running booth
```

### Root-level checklist (not scripted)
- [ ] BIOS: "Restore on AC/Power Loss" = **Power On** (`docs/ups-plan.md`).
- [ ] Tailscale: `sudo tailscale up --ssh`, sign in to the church tailnet, then disable key expiry for
      the booth (or tag it) in the admin console.
- [ ] SSH keys only + firewall (after Tailscale works): `sudo replicability/provision/audit-fixes-2026-12-16.sh ssh firewall`,
      then its `keep-firewall` step within 5 minutes. The script header lists the open ports.
- [ ] Log in once to the **Sway** session at the login screen (autologin uses the last choice).

## 4. Restore user configuration
- `~/bin` and `~/.config/systemd/user` are installed **from this repo** in step 6 —
  don't restore those from backup, or you'll reintroduce whatever drifted on the old
  machine. (That has already happened once: `~/bin` carried real LAN IPs long after
  the repo had externalised them.)
- Restore from backup only what is genuinely not in git: `~/.config/pipewire*`,
  `~/.config/soundbooth/*.conf` (real IPs / SRT streamid), `~/patchbay_profile`,
  `~/.config/freeshow`.
- Display layout (sway, primary): the output lines in `audio-routing/sway/config`, installed by
  `install-soundbooth-system.sh`. The steps below are for the **GNOME fallback session** only.
- GNOME fallback display layout: `python3 replicability/provision/generate-monitors-xml.py` writes
  `~/.config/monitors.xml` (one fixed layout per set of connected screens, so powering the
  ATEM off doesn't mirror/zoom DP-1). Re-run if a monitor is replaced (serials are in the script).
- Or use the `backup-configs.sh` / `restore-configs.sh` pair once they are completed.
- Copy Documents, Ardour (templates + important sessions), FreeShow shows from separate media backup.

## 5. Hardware bring-up
- Connect PreSonus 32SX **and power it on** before or during the first boot of the services.
- Multiple HDMI outputs for TVs, ATEM capture, etc.
- Reboot.

## 6. Enable & test services
One command installs scripts to `~/bin`, units to `~/.config/systemd/user`, and
enables exactly the right set:

```
./audio-routing/scripts/install-soundbooth-system.sh
```

Then reboot (or log out and back in) so the user session starts them.

**Do not hand-copy units instead.** The previous instructions here copied unit files
and enabled only `soundbooth.target`, which did *not* reproduce this machine: the
`.wants` symlinks that `enable` creates don't exist on a fresh box, so everything
wired only that way — the dashboard, HDMI previews, camera management,
`ffmpeg-capture-watch` — was never enabled at all.

Verify at any time, including against a running booth (read-only, exits 1 on drift):

```
./audio-routing/scripts/install-soundbooth-system.sh --check
~/bin/livestream-schedule.sh      # expect "Sun *-*-* 09:23:00" + a next run
```

Two things the installer deliberately does **not** enable, and asserts stay that way:

- **`ffmpeg-srt-relay.service`** — enabling it streams to Subsplash at *every* boot.
  It is `static`; the stream starts only via `~/bin/start-live-stream.sh`, the
  `livestream-autostart.timer` schedule, or the dashboard button.
- **`ardour.service`** — manual only: `systemctl --user start ardour.service`.

Do NOT install or enable `vlc.service` — ATEM UVC is exclusive; the program path is FFmpeg.

Real values for `~/.config/soundbooth/*.conf` (SRT streamid, camera and ATEM LAN IPs)
are **not** in git — copy them from the config backup, or from the `*.conf.example`
templates. Scripts fall back to RFC-5737 placeholder addresses, so a missing
`camera.conf` fails in a confusing way rather than loudly.

Run:
```
~/bin/soundbooth-health.sh
# Expect PASS on foh-graph (Mixer → Presonus AUX0/1)
```

Test software audio (Spotify/browser) goes to the board (Mixer/Presonus).
Program: ATEM → ffmpeg-capture (local UDP tees) → ffplay on DP-4 (HDMI TV audio, not Mixer)
                                                 → ffmpeg-srt-relay → SRT → Subsplash.
End livestream now / resume: `~/bin/stop-live-stream.sh` / `~/bin/start-live-stream.sh`
(capture + TV keep running either way).
Livestream verify: https://dashboard.subsplash.com/-d/#/media/live

## 7. Git
The project is a clone of `joelgraff/bethel-soundbooth-preliminary` (step 2). Check that
`git status` is clean and `git push` works with the booth's credentials, so later fixes reach GitHub.

## 8. Future
As the soundbooth-setup system matures, this REBUILD process will be driven by a single command that also performs source/sink discovery and applies the routing policy automatically.

See the top-level README and STATUS.md.
