# Media PC — system state

The truth about the media room's computer, as it is. Update it whenever the machine changes. (The repo-root
`SYSTEM-STATE.md` is the booth PC, not this one.)

Last verified: 2026-12-15, at the booth (bench), by Claude Code over SSH.

## Hardware

- **Board / CPU / RAM:** ASUS Z97-A/USB3.1, Intel Core i7-4790K (4 cores, 8 threads), 16 GB.
- **Disk:** one WD Blue 500 GB SATA SSD (`WDS500G2B0A`), SMART healthy (4,108 power-on hours on 2026-12-15).
  DVD drive.
- **Firmware:** legacy BIOS boot (not UEFI), MBR disk. Boot order not checked; the BIOS's "restore on AC power
  loss" not yet set.
- **Graphics:** two NVIDIA GeForce GT 720 (Kepler, `nouveau`), each with DVI-D, HDMI and VGA (outputs `DVI-D-1`,
  `HDMI-A-1`, `VGA-1` on card0; `DVI-D-2`, `HDMI-A-2`, `VGA-2` on card1). 1080p offered. No VAAPI H.264 encode.
  The CPU's Intel HD 4600 is not enabled (BIOS); untested for Quick Sync.
- **USB:** two xHCI controllers (Intel, bus 1/3; ASMedia USB 3.1, bus 5/6), plus Intel EHCI hubs. Put the audio
  interface and the capture dongles on different controllers.
- **Network:** `eno1`, DHCP on the booth's subnet (192.168.2.11 at the bench).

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
  OpenSSH, key only, `ssh -i ~/.ssh/mediaroom_ed25519 mediaroom@192.168.2.11`.

## Kiosk session (deploy/setup.sh, 2026-12-15)

- **Login:** `greetd` (display manager) starts `/usr/local/lib/mediaroom/kiosk-session.sh` as `kiosk` at boot on
  VT 7, with no login screen; the script runs Sway and restarts it if it exits. GDM is installed but disabled,
  without autologin (rollback: `sudo systemctl disable greetd && sudo systemctl enable gdm`). Why not GDM: it
  started its own login screen ~10 s after auto-logging in Sway and took the display.
- **Sway** (`/home/kiosk/.config/sway/config`, from `deploy/kiosk/sway.config`): workspace `kiosk` on the kiosk
  monitor, `tv` on the TV; no bar, no exit key, cursor hides after 8 s, no idle blanking.
- **Browsers:** `/usr/local/lib/mediaroom/kiosk-browser.sh kiosk|tv` keeps one Vivaldi app window per role open
  (reopens it within seconds), places it by process ID, full screen; the kiosk window is marked `kiosk` and keeps
  focus. Profiles in `~kiosk/.local/share/mediaroom/browser-*`, logs in `~kiosk/.local/state/mediaroom/`.
- **Settings:** `/etc/mediaroom/kiosk.conf`: `KIOSK_OUTPUT=HDMI-A-1` (the AOC 2060W3 monitor at the bench),
  `TV_OUTPUT=HDMI-A-2` (a guess until a TV is connected), and the two URLs (placeholder pages in
  `/usr/local/share/mediaroom/placeholder/` until the app exists). Re-run `setup.sh` after editing.
- **Power and boot:** sleep, suspend and hibernate masked; `GRUB_RECORDFAIL_TIMEOUT=5`, so after a power cut the
  boot menu doesn't wait forever.
- **Tested 2026-12-15:** boots into the kiosk twice in a row; a killed browser reopens full screen with no
  "restore pages" prompt; a killed Sway comes back with both windows. Not yet tested: a real TV on the second
  output (hotplug).
- **Admin:** `sudo systemctl stop greetd` stops the kiosk (start to resume); screenshot over SSH:
  `sudo -u kiosk XDG_RUNTIME_DIR=/run/user/1001 WAYLAND_DISPLAY=wayland-1 grim -o HDMI-A-1 /tmp/k.png`.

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
