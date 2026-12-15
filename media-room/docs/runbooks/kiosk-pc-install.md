# Media PC: install Ubuntu beside Windows, run from the booth

For Joel, at the PC. Your part is about 20 minutes: get Windows ready, boot the PC from a USB stick and
turn on SSH. Claude Code on the booth then does the rest over the booth's subnet (check the disk, shrink
Windows, install Ubuntu, Tailscale), and later runs the hardware test (G2). Decisions behind this:
`../decisions-log.md`, 2026-12-15 (media PC set-up).

**Why dual-boot:** the demo records the PreSonus mixer on this PC's Windows with PreSonus Capture (demo
Test A). Windows stays until the demo is done, then comes off. Ubuntu boots by default.

**Why not a network (PXE) install:** it needs a boot server on the booth PC answering on the church
network, cleared with the IT manager, and it would resize Windows before anyone had looked at the disk.
It would only save writing one USB stick.

## What you need

- A USB stick, 8 GB or more (it gets erased).
- The Ubuntu 26.04 LTS desktop image (ubuntu.com/download/desktop).
- Ethernet to the PC on the booth's subnet, plus a monitor, keyboard and mouse.

## 1. In Windows (10 minutes)

1. **Back up** anything on this PC you want to keep. Resizing a disk is normally safe, but not always.
2. **BitLocker / Device encryption:** Settings → Privacy & security → Device encryption (or Control Panel →
   BitLocker). If it's on, save the recovery key somewhere off this PC. Claude Code checks from Ubuntu
   too; an encrypted disk can't be resized from Linux, so it may ask you to turn encryption off.
3. **Fast Startup off:** Control Panel → Power Options → "Choose what the power buttons do" → "Change
   settings that are currently unavailable" → untick "Turn on fast startup" → Save. (With it on, Windows
   leaves its disk half-hibernated and Linux won't resize it.)
4. **Don't shrink C: yourself.** Claude Code does it after looking at the disk.
5. **Make the USB stick:** write the Ubuntu image to it with Rufus or balenaEtcher (on this PC or any other).
6. Note the PC's make and model (sticker, or System Information) for the record.
7. **Shut down** (Start → Power → Shut down).

## 2. Boot from the stick (5 minutes)

- Power on and open the boot menu (often F12; F2, Del or F10 for the BIOS) and pick the USB stick.
- **Secure Boot** can stay on.
- If you're in the BIOS and see **"Restore on AC power loss"**, set it to **Power On** (needed in the room,
  which has no UPS; fine to leave for later).
- At Ubuntu's menu choose **Try Ubuntu** (not Install). Close the installer window if it opens by itself.

## 3. Turn on SSH (2 minutes)

Check the network icon shows a wired connection, then open a terminal (Ctrl+Alt+T) and paste:

```bash
gsettings set org.gnome.desktop.session idle-delay 0
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'
sudo apt update && sudo apt install -y openssh-server
sudo passwd ubuntu
ip -4 -brief addr
```

`passwd` asks for a new password twice: make up a temporary one (it disappears when the live session
ends). Tell Claude Code that password and the address on the line that starts with `en…`. On the booth's
subnet it looks like `192.168.2.57/24`; use the part before the `/`.

Leave the PC on the Ubuntu desktop with the stick in.

## 4. What Claude Code does next (nothing for you unless it asks)

1. Connects as `ubuntu@<address>` from the booth.
2. **Looks before touching:** the disks and partitions, whether Windows is encrypted or hibernated, how
   much space Windows uses, the disk's health (SMART) and a trial resize. It reports what it found and the
   sizes it plans to use before changing anything.
3. **Backs up** the Windows user folders to the NAS (`Soundbooth/Backups/`, one tar file plus a file list),
   reading Windows read-only, and checks the NAS copy by hash. If Windows is too full to shrink enough,
   it clears what Joel agrees to (on 2026-12-15: Videos, Downloads, the Recycle Bin), only after the check.
4. **Shrinks Windows** (Windows keeps at least 60 GB free; Ubuntu gets 200 GB or more), or uses a spare
   second drive if there is one.
5. **Installs Ubuntu** into the free space: computer name `mediaroom`, user `mediaroom` with passwordless
   sudo (Claude Code's administrator account; the kiosk screen gets its own `kiosk` account without admin). It drives the installer from
   SSH if the 26.04 installer allows it; if not, it tells you exactly what to click in the installer, and
   the disk step is already done, so it's "install in the free space".
6. Tells you when to **remove the stick and restart**. Ubuntu boots by default; Windows stays in the boot
   menu.
7. Puts the PC on **Tailscale** (`mediaroom`) and gives you a login link: open it and approve the machine
   with the same account as the booth (`joelgraff@`). From then on it reaches the PC as
   `ssh mediaroom` from the booth (OpenSSH over Tailscale with the booth's key; Tailscale SSH is off because the
   tailnet puts it in "check" mode), and runs the scripted parts of G2 (`bench.sh info`, `whisper`,
   `render`).

## 5. G2 parts that need you there

Claude Code runs the commands; these need hands, eyes or ears.

- **Audio interface:** plug in the 2i2 (and the PreSonus, for G1), each on its own USB port, and say which
  ports (front or back). Talk or play into it while it records.
- **Capture dongles:** C1 (any HDMI camera will do for the test) and the laptop's, each on a port on a
  different USB controller from the audio interface if the PC has more than one (`bench.sh info` shows the
  tree).
- **Two outputs at 1080p:** monitor on one output, a TV (or second monitor) on the other. Both show a
  picture at 1920×1080; unplug and replug the TV and check nothing moves on the monitor.
- **Laptop delay on the TV:** once the laptop's dongle shows on the TV, film both screens with a phone
  while a stopwatch page runs on the laptop; the difference is the delay.
- **Fan noise:** phone sound meter about where the back seat will be, with the PC idle and while whisper
  runs.

## Undo

- To remove Ubuntu before the demo: boot Windows, delete the Ubuntu partitions in Disk Management and
  extend C: back. Windows still boots from the BIOS boot menu; Claude Code can tidy the boot entries.
- To remove Windows after the demo: Claude Code does it from Ubuntu (delete its partitions, grow Ubuntu's,
  update GRUB), once Joel confirms the demo recordings are copied off.
