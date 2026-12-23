# Media PC — system state

The truth about the media room's computer, as it is. Update it whenever the machine changes. (The repo-root
`SYSTEM-STATE.md` is the booth PC, not this one.)

Last verified: 2026-12-22, at the booth (bench), by Claude Code over SSH (analysis, updates and a restart; see the end).
Stand-in laptop added 2026-12-23 (see "Stand-in laptop").

## Hardware

- **Board / CPU / RAM:** ASUS Z97-A/USB3.1, Intel Core i7-4790K (4 cores, 8 threads), 16 GB.
- **Disk:** one WD Blue 500 GB SATA SSD (`WDS500G2B0A`), SMART healthy (4,108 power-on hours on 2026-12-15).
  DVD drive.
- **Firmware:** legacy BIOS boot (not UEFI), MBR disk. Boot order not checked; the BIOS's "restore on AC power
  loss" not yet set.
- **Graphics:** two NVIDIA GeForce GT 720 (Kepler, `nouveau`), each with DVI-D, HDMI and VGA (outputs `DVI-D-1`,
  `HDMI-A-1`, `VGA-1` on card0; `DVI-D-2`, `HDMI-A-2`, `VGA-2` on card1). 1080p offered. No VAAPI H.264 encode.
  1 GB each. No video decode either: the kernel log has `msvld: init failed` (missing `nv106_fuc084` firmware).
  NVIDIA's own driver no longer supports Kepler on current kernels. `wl-mirror` hangs at "configuring wayland
  window" (also with software GL), probably the two-card setup. The CPU's Intel HD 4600 is not enabled (BIOS; not
  in `lspci`); the Z97-A has its HDMI, DP, DVI and VGA outputs. Recommended next visit: test those with both
  cards out (decisions log, 2026-12-15 screens). GNOME (admin mode) can't drive card1 at all.
- **USB:** two xHCI controllers (Intel, bus 1/3; ASMedia USB 3.1, bus 5/6), plus Intel EHCI hubs. Put the audio
  interface and the capture dongles on different controllers.
- **Network:** `eno1`, DHCP on the booth's subnet (192.168.2.11 at the bench; reach it by name, `mediaroom.local` on the LAN or `mediaroom` over Tailscale, not by address); a second wired port `enp8s0`, unused. **No Wi-Fi
  adapter.** At every boot the first DHCP request goes unanswered and the address comes ~35-45 s after the link (6 of 6
  boots; cause not confirmed, likely the switch port). Nothing at the kiosk waits for it any more.

## Disk layout (MBR)

| Partition | Size | What |
|---|---|---|
| sda1 | 500 MB | Windows System Reserved (boot flag) |
| sda2 | 265 GiB | Windows 10 `C:` (shrunk 2026-12-15; ~38 GB free; chkdsk scheduled for its next boot) |
| sda4 | 199 GiB | Ubuntu `/` (ext4) |
| sda3 | 530 MB | Windows recovery |

Partition table before the shrink: `sda1 start 2048 size 1024000; sda2 start 1026048 size 974657884; sda3 start
975685632 size 1085440`. Windows' user files from before the clear-out are on the NAS (below).

## Operating systems

- **Ubuntu 26.04.1 LTS** (desktop, minimal), default in GRUB (menu shown 5 s, `GRUB_DISABLE_OS_PROBER=false`).
- **Windows 10**, second in the GRUB menu, kept for demo Test A and the demo; comes off after the demo.
- Time zone America/Chicago.

## Accounts and access

- **`mediaroom`:** admin; Claude Code's account. Passwordless sudo (`/etc/sudoers.d/90-mediaroom-admin`). SSH
  with keys only (`allow-pw: false`); the booth's key is `~/.ssh/mediaroom_ed25519` on the booth. The console
  password is Joel's to keep (not in git).
- **`kiosk`:** created by `deploy/setup.sh` (2026-12-15): no admin rights, no password (locked), home 750. Its
  Sway config is root-owned, so it can't change its own session.
- **Tailscale:** 1.106.6, host `mediaroom` (100.65.40.118) on the `joelgraff@` tailnet, approved by Joel 2026-12-15.
  **Tailscale SSH is on** (`tailscale set --ssh=true`). Joel changed the tailnet's SSH policy from "check" to
  "accept" (2026-12-15), so there's no browser login. From the booth: `ssh mediaroom` (entry in the booth's
  `~/.ssh/config`); over the tailnet Tailscale SSH answers and the key isn't used. Fallback on the local network:
  OpenSSH, key only, `ssh -i ~/.ssh/mediaroom_ed25519 mediaroom@mediaroom.local` (mDNS; the address is DHCP, 192.168.2.11 at the bench).

## UI-1 prototype (2026-12-16)

- **`mediaroom-prototype.service`** (system unit, `DynamicUser`, restarts on failure): `python3
  /usr/local/share/mediaroom/prototype/serve.py --port 8000`, from `prototype/` in the repo via `deploy/setup.sh`.
  Listens on all addresses so phones on the room network can open the consent and review pages (QR codes point at
  `http://<hostname>.local:8000`, i.e. `mediaroom.local`, made with `qrencode`; `MEDIAROOM_QR_HOST` overrides it, e.g. with an IP); only requests from the PC itself may change the flow. State is
  in memory. It doesn't wait for the network (2026-12-22; before, the kiosk's page came ~40 s after its screen at boot).
  Firewall (ufw) is inactive, and the phone pages have no login: fine for sample data only. Guide: `prototype/README.md`.

## Stand-in laptop (2026-12-23)

An old Linux laptop (hostname was `t340s`) stands in for the media PC while the real PC is away or off. It runs only the
UI-1 prototype; none of the kiosk session, `panels.json`, capture or audio hardware is on it. **Not** set up with
`deploy/setup.sh` (that script takes over a whole machine).

- **Names:** hostname `mediaroom`, so it answers `mediaroom.local` (mDNS, on the room's Wi-Fi, 192.168.2.99 at the bench).
  Tailnet node **`shawty-laptop`** (100.84.144.35; the node name was left as it came, Joel 2026-12-23).
  **Both machines claim `mediaroom.local`: keep the real PC off the network while the laptop is the stand-in**, or
  one of them becomes `mediaroom-2.local` and the QR codes can point at the wrong one. The real PC stays `mediaroom` on the tailnet.
- **Software:** a git clone at `~/Projects/bethel-soundbooth-preliminary` (update with `git pull`, then
  `systemctl --user restart mediaroom-prototype`). `qrencode` installed.
- **Service:** user unit `~/.config/systemd/user/mediaroom-prototype.service` (`serve.py --port 8000`,
  `MEDIAROOM_QR_HOST=mediaroom.local`, `Restart=always`); user lingering is on, so it starts at boot with nobody logged in.
  **Tested:** after a reboot it was back with 0 restarts, `/kiosk`, `/tv`, `/phone` return 200 by `mediaroom.local`,
  `shawty-laptop` and the address, and a POST to `/api/state` from another machine is refused (403).
- **Access:** OpenSSH, key login from the booth: `ssh shawty-laptop` (booth `~/.ssh/config` entry, user `user`, the same key as
  the real PC, `~/.ssh/mediaroom_ed25519`). `sudo` on the laptop asks for a password (unlike the real PC), so Claude Code cannot
  install or restart system services there.
- **Not tested:** a phone scanning a QR code on the room's Wi-Fi (mDNS may be blocked there; then set the unit's
  `MEDIAROOM_QR_HOST` to the address). Not checked whether the laptop itself runs a kiosk session.
- The booth's own lookup of `mediaroom.local` failed for a while on 2026-12-23 even though the laptop answered a direct mDNS
  query; it recovered by itself (cause not found; Spotify and FreeShow also bind port 5353 on the booth).

## Machine audit (2026-12-16)

- **machine-audit kit** (operator's, sha256 `7b407eed…c50f04`), installed `--intermittent`: `/usr/local/bin/machine-audit`,
  `machine-audit.timer` every 20 min runs `machine-audit run --if-due` (a report once it's over 6 days old; never Sat/Sun).
  Read-only; reports in `/var/lib/machine-audit` (group `adm`; `mediaroom` is in `adm`). Kit copy in `~/machine-audit`.
- `/etc/machine-audit.conf` (backup `.orig`): `REQUIRED_UNITS="mediaroom-prototype.service greetd.service
  tailscaled.service ssh.service NetworkManager.service"`. **Change it when UI-2 replaces `mediaroom-prototype`.**
- Added for it: `debsums smartmontools shellcheck` (smartmontools enabled `smartd`, its package default).
- The booth fetches the report hourly over SSH and Claude reviews both on Tuesdays (booth side: repo-root `STATUS.md`).
  Baseline approved by the operator 2026-12-16 08:56. The next report will list `mediaroom-browser-refresh` (added
  2026-12-22) as a change; `sudo machine-audit approve` accepts it.

## Automatic updates (2026-12-22)

- `unattended-upgrades` (daily, 6-7 am, or at the next start if the PC was off) installs Ubuntu's updates and, by
  `/etc/apt/apt.conf.d/52mediaroom-upgrades`, **Vivaldi and Tailscale**. Snaps update themselves.
- A new kernel restarts the PC at **4:00 am**, only when one is waiting.
- `mediaroom-browser-refresh.timer` (4:20 am) closes the kiosk's browsers if Vivaldi was replaced since they started; the
  panel keeper reopens them on the new version in ~2 s. Check: `sudo /usr/local/lib/mediaroom/kiosk-browser-refresh.sh --check`.
- When the recorder exists, both the restart and the refresh must respect its "room busy" hold.
- Tested 2026-12-22: Vivaldi 8.3.4191.57 -> .64 by this route, browsers reopened, restart clean.

## Kiosk session (deploy/setup.sh, 2026-12-15)

- **Login:** `greetd` (display manager) starts `/usr/local/lib/mediaroom/kiosk-session.sh` as `kiosk` at boot on
  VT 7, with no login screen; the script runs Sway and restarts it if it exits. GDM is installed but disabled,
  without autologin (rollback: `sudo systemctl disable greetd && sudo systemctl enable gdm`). Why not GDM: it
  started its own login screen ~10 s after auto-logging in Sway and took the display.
- **Sway** (`/home/kiosk/.config/sway/config`, from `deploy/kiosk/sway.config`): workspace `kiosk` on the kiosk
  monitor, `tv` on the TV; no bar, cursor hides after 8 s, no idle blanking. One key: Ctrl+Alt+Shift+A (admin mode).
- **Panels** (guide: `deploy/kiosk/README.md`): `/usr/local/lib/mediaroom/kiosk-panels.py` lays out each screen
  from `/etc/mediaroom/panels.json` as borderless floating windows (Vivaldi app windows or programs) at exact
  rectangles, placed by process ID. It restarts closed panels, follows TV hotplug, applies an edited
  `panels.json` live and puts back drifted panels every 2 s. Now (2026-12-16): one full-screen panel per screen from
  the UI-1 prototype: kiosk `http://127.0.0.1:8000/kiosk`, TV `http://127.0.0.1:8000/tv` (on a hidden workspace while
  no TV is connected). The previous layout is `/etc/mediaroom/panels.json.bak-20261216-040358`. Profiles in `~kiosk/.local/share/mediaroom/browser-<screen>-<panel>`, logs in
  `~kiosk/.local/state/mediaroom/` (`panels.log`, `panel-*.log`).
- **Settings:** `/etc/mediaroom/kiosk.conf`: `KIOSK_OUTPUT=HDMI-A-1` (the AOC 2060W3 monitor at the bench),
  `TV_OUTPUT=HDMI-A-2` (a guess until a TV is connected). Re-run `setup.sh` after editing. What the screens show
  is in `panels.json` (setup creates it once, never overwrites it).
- **Admin mode:** Ctrl+Alt+Shift+A ends the kiosk session (`kiosk-admin.sh`; `kiosk-session.sh` sees the flag and
  exits). greetd's `default_session` is then `admin-greeter.sh`: tuigreet offering only the Ubuntu (GNOME) session
  (`/usr/local/share/mediaroom/admin-sessions/`), log in as `mediaroom`. Back to the kiosk: "Return to kiosk" in
  GNOME, or 3 min at the login screen with nobody logged in, or `sudo return-to-kiosk` over SSH. That command
  removes `/run/greetd.run` (greetd's once-per-boot marker for the kiosk) and restarts greetd; `_greetd` may run
  it via `/etc/sudoers.d/91-mediaroom-greeter`. `kiosk-session.sh` kills leftovers of earlier kiosk sessions
  at start (they had opened windows in the new Sway).
- **Power and boot:** sleep, suspend and hibernate masked; `GRUB_RECORDFAIL_TIMEOUT=5`, so after a power cut the
  boot menu doesn't wait forever.
- **Tested 2026-12-15:** boots into the kiosk twice in a row; a killed browser reopens full screen with no
  "restore pages" prompt; a killed Sway comes back with both windows (with the earlier single-window keeper).
  Panels: a three-panel layout saved live applied in ~1 s, edge to edge; at a cold start one panel drifted to its
  tiled size and the size check put it back; a virtual TV output (`swaymsg create_output`, named as `TV_OUTPUT` for
  the test) got its panels when plugged and lost them when unplugged, the kiosk unmoved. Admin mode, end to end (the
  key's command run over SSH, the login typed into the console): the kiosk session ended cleanly, the login
  screen offered Ubuntu only, `mediaroom` got a GNOME Wayland session on seat0, "Return to kiosk"'s command
  brought the kiosk back; the 3-minute timeout also brought it back. GNOME could not use the second card
  (`Failed to open gpu '/dev/dri/card1': No suitable mode setting backend found`), so in admin mode a TV on
  card1 stays dark. Not yet tested: a real TV; the key pressed on the real keyboard.
- **Over SSH:** `sudo return-to-kiosk` restarts the kiosk; `sudo systemctl stop greetd` blanks the screens.
  Screenshot: `sudo -u kiosk XDG_RUNTIME_DIR=/run/user/1001 WAYLAND_DISPLAY=wayland-1 grim -o HDMI-A-1 /tmp/k.png`
  (Sway's socket for `swaymsg`: the newest `/run/user/1001/sway-ipc.*.sock`; older ones are stale).

## NAS

WD My Cloud Pro, 192.168.1.20 (reachable from the booth's subnet). Shares used: `Soundbooth` (login needed),
`Sunday Sermons`. Not mounted on the media PC yet. The 2026-12-15 Windows backup is in
`Soundbooth/Backups/media-pc-windows-2026-12-15/` (`windows-users-Church-Public.tar`, 294 GB, SHA-256
`246d18c87f261a263d59b85eb37d72f634cdfe2551360f6dca1063f7a0f09889`; `file-list.txt`; `README.txt`).

## The install USB stick

The Ubuntu 26.04.1 stick ("USB DISK 3.2", 32 GB) had its boot signature cleared at the end of the install, so the
BIOS skips it. Its first 512 bytes are saved at `/root/usb-stick-first-512-bytes.bin`. To use it again, rewrite it
from the booth (`~/Downloads/ubuntu-26.04.1-desktop-amd64.iso`, Disk Image Writer), or put the two bytes back:
`printf '\x55\xaa' | sudo dd of=/dev/sdX bs=1 seek=510 conv=notrunc`.

## G2 results so far

- whisper.cpp `small.en`, 8 threads, nice 15: 30 min of sermon in 405 s (4.4× real time), from the live session.
- Render (`bench.sh render 10`, installed system): 10 min of 1080p30 with nine crossfades and caption cards, x264
  medium CRF 20, nice 15: **224 s (2.7× real time)**; for scale, the booth's Ryzen 3600X runs the same test at about
  3.1×. So a 30-minute conversation video renders in roughly 11 minutes. No hardware H.264 encode (GT 720s). CPU
  package 58–59 °C under load (warning level 80 °C).
- Still to run: both outputs, audio interface, dongles, load (recording during whisper + render), fan noise.

## Analysis 2026-12-22 (what's left)

Healthy: no failed units, disk 8%, SMART clean, repo and PC in step, kiosk and page server without a crash since 12-16.
Fixed the same day: updates, the startup wait, these notes. Still open:

- **Before real recordings:** NAS share not mounted, nothing backed up; phone pages without login and the firewall off;
  sound untested (WirePlumber aborted three times on setup day, stable since; `mediaroom` isn't in the `audio` group, so
  `aplay -l` over SSH says "no soundcards", though the kernel sees three cards).
- **At the PC:** BIOS "restore on AC power loss"; unplug the Ubuntu install stick; connect a TV; try the CPU's graphics.
- The browser is **not** locked down, on purpose (decisions log, 2026-12-22).
