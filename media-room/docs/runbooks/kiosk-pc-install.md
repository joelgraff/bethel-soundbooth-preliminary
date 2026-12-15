# Media PC: install Ubuntu beside Windows and put it on the network

For Joel, at the PC. About an hour, most of it waiting. When you reach the end, Claude Code on the booth
takes over by SSH and runs the hardware test (G2) and, later, the setup script. Decisions behind this:
`../decisions-log.md`, 2026-12-15 (media PC set-up).

**Why dual-boot:** the demo records the PreSonus mixer on this PC's Windows with PreSonus Capture (demo
Test A). Windows stays until the demo is done, then comes off. Ubuntu boots by default.

## What you need

- A USB stick, 8 GB or more (it gets erased).
- The Ubuntu 26.04 LTS desktop image (ubuntu.com/download/desktop).
- Ethernet to the PC (the booth subnet, where the NAS is), plus a monitor, keyboard and mouse.
- Somewhere to keep a password for the PC's `mediaroom` account.

## 1. In Windows (10 minutes)

1. **Back up** anything on this PC you want to keep. Resizing a disk is normally safe, but not always.
2. **BitLocker / Device encryption:** Settings → Privacy & security → Device encryption (or Control Panel →
   BitLocker). If it's on, save the recovery key somewhere off this PC first. Ubuntu's installer may refuse
   to resize an encrypted disk; if so, turn encryption off and wait for it to finish decrypting.
3. **Fast Startup off:** Control Panel → Power Options → "Choose what the power buttons do" → "Change
   settings that are currently unavailable" → untick "Turn on fast startup" → Save.
4. **Make room:** Disk Management (right-click Start) → right-click C: → Shrink Volume. Leave Windows at
   least 60 GB free for itself and give Ubuntu **as much as you can, 200 GB or more** (recordings and video
   live on it until they reach the NAS). If the PC has a second drive you don't need, put Ubuntu on that
   instead and skip the shrink.
5. **Make the USB stick:** on this PC, write the Ubuntu image to the stick with Rufus or balenaEtcher.
6. Note the PC's make and model (sticker or System Information) for the record.

## 2. BIOS settings (5 minutes)

Restart into the BIOS (usually F2, Del or F10 at power-on).

- **Boot from the USB stick** (boot menu, often F12), or put USB first in the boot order.
- **Secure Boot** can stay on.
- While you're there, if you see it: **"Restore on AC power loss" → Power On.** (Needed in the room; the
  plan has no UPS. Fine to leave for later.)

## 3. Install Ubuntu (20–30 minutes)

Boot from the stick → Try or Install Ubuntu → Install.

- **Connect to the network** (Ethernet) and **install third-party software** for graphics and Wi-Fi when
  offered.
- **Disk:** choose the option that installs Ubuntu **alongside Windows** (into the free space). **Do not
  choose "Erase disk".** If the installer only offers manual partitioning, stop and tell Claude Code what it
  shows.
- **Your name:** Media Room. **Computer name:** `mediaroom`. **Username:** `mediaroom`. A password (keep it
  safe), and **require the password to log in** for now (the setup script sets up the kiosk login later).
- Restart and remove the stick. The boot menu should list Ubuntu first and Windows Boot Manager below it.

## 4. First boot: updates, then the network (10 minutes)

Log in, open a terminal (Ctrl+Alt+T), and paste these one block at a time.

```bash
sudo apt update && sudo apt full-upgrade -y
```

Put it on Tailscale, as the booth is (log in with the same account as the booth's, `joelgraff@`):

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --ssh --hostname mediaroom
```

It prints a link: open it, log in, approve the machine. Then let the setup run unattended over SSH during
the bench period (passwordless sudo for `mediaroom`; to be reviewed when the setup script splits admin and
kiosk users in M0):

```bash
echo 'mediaroom ALL=(ALL) NOPASSWD: ALL' | sudo tee /etc/sudoers.d/90-mediaroom-bench
sudo chmod 440 /etc/sudoers.d/90-mediaroom-bench
```

Keep it awake while it's being tested (Settings → Power → Screen Blank "Never", Automatic Suspend off).

## 5. Tell Claude Code

Say "the media PC is on Tailscale". From the booth, Claude Code checks it can reach it
(`ssh mediaroom@mediaroom`), copies `media-room/deploy/` across, installs the test tools and runs the
scripted parts of G2 (`bench.sh info`, `whisper`, `render`). If SSH asks for a login link ("check" mode
in the tailnet's SSH policy), open the link it prints and approve.

## 6. G2 parts that need you there

Claude Code runs the commands; these need hands, eyes or ears.

- **Audio interface:** plug in the 2i2 (and the PreSonus, for G1), each on its own USB port, then say which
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

- To remove Ubuntu before the demo: boot Windows, delete the Ubuntu partitions in Disk Management, then
  remove the Ubuntu boot entry (`bcdedit`; or leave it, Windows boots from the BIOS boot menu).
- To remove Windows after the demo: Claude Code does it from Ubuntu (delete its partitions, grow Ubuntu's,
  update GRUB), once Joel confirms the demo recordings are copied off.
