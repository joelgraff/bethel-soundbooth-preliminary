# Media Room — Decisions Log

This log is the master record (since 2026-12-15, evening): it lives in the repo and is updated in the session a decision
is made. Entries before then were written in the claude.ai project; their `claude/<name>.md` paths mean `context/<name>.md`
(or `context/older/<name>.md`), and their claude.ai links to the development plan and wizard design now mean
`development-plan.md` and `wizard-design.md` in this folder.

## 2026-12-23 (later): an old laptop is the stand-in for the media PC
- **Joel:** wanted a laptop to act as a "proxy" for the media PC; chose **stand-in** (it runs the room's software in the
  PC's place), not an SSH jump host or a web proxy.
- **So:** the UI-1 prototype runs on the laptop as a user service (starts at boot); the laptop's hostname is `mediaroom`,
  so `mediaroom.local` finds it; it is on the tailnet as `shawty-laptop` (Joel kept that name) with key SSH from the
  booth. `deploy/setup.sh` is deliberately **not** run on it. Details in `SYSTEM-STATE.md` "Stand-in laptop".
- **Out of date now:** nothing replaced. **Open:** both machines claim `mediaroom.local` (keep the real PC off the network
  while the laptop stands in); a phone test on the room's Wi-Fi; the admin password for the real PC's console is unknown
  (reset over SSH with `sudo passwd mediaroom`, not done yet).

## 2026-12-23: the media room is addressed by name, not by IP
- **Joel:** asked for a host name so he does not have to worry about a static IP.
- **So:** QR codes (`prototype/serve.py`, `qr_host()`) and the SSH fallback now use `mediaroom.local` (mDNS; the PC's
  hostname + `.local`, `MEDIAROOM_QR_HOST` overrides). Admin from the booth keeps using `mediaroom` over Tailscale
  (MagicDNS, 100.65.40.118). **Replaces** the raw `192.168.2.11` in QR codes and the SSH line.
- **Out of date now:** "fixed address" as a G3 requirement (kiosk-plan G3 note updated). **Open:** mDNS does not cross
  isolated or guest Wi-Fi; the room's protected login may be exactly that. If phones cannot open the QR page there, set
  `MEDIAROOM_QR_HOST` to the address and ask for a DHCP reservation.
- **Not yet on the media PC:** the new `serve.py` is in the repo only; it reaches the PC with the next `deploy/setup.sh`
  run (QR codes there still show the IP until then).

## 2026-12-22 (later): the room uses Wi-Fi with a protected login, not a wired drop
- **Joel:** there is no Wi-Fi unit near the room, the network need isn't enough to ask for a wired connection, and he can
  probably get a protected login, just not on the soundbooth network. **Replaces** option 1 (wired port) in the entry below.
- **So:** the PC needs a Wi-Fi adapter (Linux driver in the kernel, external antennas; not bought). The booth reaches it by
  Tailscale. Recording and the kiosk must work with no network at all; copies to the NAS wait and retry.
- **To find out:** signal in the room (test with a phone on that network); password login or a web sign-in page (needs to
  be a password); may devices on it talk to each other (phones opening the QR pages); does it reach the NAS (192.168.1.20).
  If not the NAS: the booth PC passes copies on over Tailscale (to be designed).

## 2026-12-22: updates automatic; browser not locked down; the room's network
- **Joel:** automatic updates have to happen. Done: Ubuntu, Vivaldi and Tailscale install by themselves; a restart at
  4 am only for a new kernel (`SYSTEM-STATE.md`, "Automatic updates").
- **Joel:** wants the keyboard shortcut (opening a normal browser window from the kiosk) kept; locking the kiosk
  browser down isn't critical here. No browser policy will be added.
- **Joel:** in the basement the PC will be on a Wi-Fi node, probably with a guest login; he doubts the booth's Wi-Fi
  reaches it. **Not decided.** Facts: the PC has no Wi-Fi adapter, only wired ports. Tailscale already gives the booth
  `ssh mediaroom` from any network with internet. What a guest network probably blocks: phones reaching the PC (the QR
  pages) and the NAS. Options, best first (Claude Code): (1) IT puts a wired port at the node, or a drop, on the booth's
  network; (2) guest network + Tailscale, with the booth PC passing on the NAS only; phones still need solving.

## 2026-12-16: C's layout for every screen; colours open
- **Joel:** "Colors aren't much of an issue and I'm more open to variation in them. Information load and layout are
  my concern." He likes the purple-button layout (C, soft and friendly) rather than the green-button one (A, warm
  and calm); A's and C's backgrounds were too similar to tell apart.
- **So:** C's layout is the look (centred column on one rounded panel; faces instead of forms; headline, one line,
  one pill button). Colours are C's for now and can change. B was already out.
- **Claude Code** redrew the whole flow on the canvas in C's layout and took more off the main screens to keep the
  load down: tile descriptions, the My projects list, the photo-upload QR, the email field, the under-18 note and
  the phone's "we checked it" list. Each appears only when it applies or one click away (`ui-roadmap.md`, "The
  look"). Joel can put any of them back.
- Copies: `~/Pictures/media-room/` on the booth computer; https://claude.ai/artifact/2AHE9gesbxuUZ8fiPvjwdV
- **Out of date now:** the Figtree and teal palette in older notes; the look is no longer an open question.

## 2026-12-16: look B dropped; A and C remain
- **Joel**, after seeing the three looks for the room check: likes the other two styles more than "the plain one".
  Taken as dropping **B, clear and bright** (white, one blue, left-aligned, nothing boxed in), the plainest of the
  three. Still to choose: **A, warm and calm**, or **C, soft and friendly**, or a mix of the two.
- The canvas's "three looks" row keeps B for reference; nothing is redrawn until Joel picks.

## 2026-12-16: UI roadmap approved; TV follows the kiosk; mouse; plain screens
- **Joel:** likes the roadmap (`ui-roadmap.md`), taken as approving it with its consolidations: four tiles (Add media
  moves into My projects as "Add photos"), "Who's here" (start, consent and names per mic in one screen), a room
  check that runs by itself, no Produce screen, review and approve on the phone, four stages instead of eight steps.
  Joel can still drop any one.
- **TV:** agreed. The TV gets its own page, `/tv`, that follows the kiosk: the same content drawn room-sized,
  different only where the room needs it (seat map, prompter with the REC light, a preview). Refines "same screen on
  both" (2026-12-15); `panels.json` keeps `same_as` until `/tv` exists.
- **Input:** mouse and keyboard, no touch monitor. Joel expects people to sit at the table with the keyboard and mouse
  for the non-podcast work. Screens are still drawn with large targets.
- **Look:** open to other directions. Joel's rule: **simple, clear directions, not information-loaded panels that
  look like diagnostics.** Claude Code redrew the room check and recording screens plainer and drew two more looks
  on the canvas to compare.
- **Who designs:** agreed. Joel owns the look and the screen layouts on the canvas; Claude Code turns approved
  artboards into the app and keeps the canvas, `ui-roadmap.md` and `wizard-design.md` in step.
- **Out of date now:** `wizard-design.md`'s five tiles and eight-step list (updated today); "Same screen on both"
  in `deploy/kiosk/README.md` (now: until `/tv` exists); `context/mockups/` colours and fonts once a look is chosen.

## 2026-12-15 (UI roadmap): screen map, look and roadmap proposed
- **Joel:** asked for a start-to-finish plan for the kiosk UI: are the wizard screens mapped, how it will look, cover
  every use case without redundant screens, make it friendly, and a roadmap.
- **Proposed (Claude Code), not yet decided:** `ui-roadmap.md` and a design canvas
  (https://claude.ai/artifact/BvEX866FLTUyguS3isNtJ5: screen map, the look, Home, Who's here, Room check, Record,
  the TV while recording, phone review). One path for every project, tiles as presets; four tiles (Add media moves
  into My projects); start, consent and names merged into "Who's here"; one self-running room check; no Produce
  screen; review and approve on the phone; four stages shown instead of eight steps; a "warm and calm" look
  (Figtree stored locally, paper, teal, apricot, coral for recording only). Roadmap UI-0 to UI-6, with a clickable
  prototype on the real kiosk before M0 code.
- **Waiting on Joel:** the consolidations, the TV (own `/tv` page that follows the kiosk, or the same screen), touch
  monitor or mouse, the look, who designs what.
- **Out of date if approved:** `wizard-design.md` (five tiles, eight steps), `context/mockups/` colours and fonts.

## 2026-12-15 (screens): seamless panels, same screen on both, admin mode to GNOME
- **Joel:** wants the booth's seamless, windowless panels; "just the framework" for now, because he wants to
  design the screens himself. Both screens should perhaps show the same screen. The kiosk monitor needs a way into
  an admin mode: a regular GNOME desktop.
- **Built (Claude Code):** `kiosk-panels.py` lays each screen out from `/etc/mediaroom/panels.json` as panels, each
  its own borderless window (web page or program) at an exact rectangle. It keeps them running, follows TV hotplug,
  applies an edited file live and puts back panels whose size drifts. Default: the kiosk placeholder as one panel,
  and `"tv": {"same_as": "kiosk"}`, so the TV shows the same panels as separate copies at its own resolution. Admin
  mode: **Ctrl+Alt+Shift+A** at the kiosk ends the kiosk session; a text login (tuigreet) offers the GNOME desktop
  as `mediaroom`; "Return to kiosk" in GNOME, or 3 minutes with nobody logged in, brings the kiosk back.
  Guide: `deploy/kiosk/README.md`.
- **Build choices:** panels are floating windows placed by rectangle, not tiled, because Sway's tiling resize didn't
  converge on exact sizes at the booth. The same screen is shown as copies, not mirrored, because `wl-mirror` hung on
  this PC's graphics. GDM stays disabled: the admin login is greetd's own, so there's one display manager.
- **Found while testing:** greetd starts the kiosk only once per boot (`/run/greetd.run`), so `return-to-kiosk`
  replaces `systemctl restart greetd`. Leftovers of an ended kiosk session opened windows in the next one;
  `kiosk-session.sh` now kills them at start.
- **Graphics cards (Joel asked if the two GT 720s are enough):** Claude Code's recommendation, not yet decided:
  buy nothing. The GT 720s only run on the open-source driver here (the NVIDIA driver for them is no longer
  supported), with no video decode, no encode and low clocks, and two separate cards make Sway copy between them (GNOME, in admin mode, can't use the second card at all).
  The CPU's own Intel HD 4600 (off in the BIOS now) is likely better: solid driver, H.264 decode and encode, and
  DisplayPort that can drive 4K at 60 Hz. Next visit: test the motherboard outputs with both cards out; else one
  GT 720 for both screens; buy a card (about $100: Arc A310 or RX 6400) only if both fail.

## 2026-12-15 (kiosk mode): the media PC boots into the kiosk
- **Joel:** set Ubuntu up for kiosk mode now. Done by `deploy/setup.sh` (first part of M0's setup script; M2's kiosk
  session): a `kiosk` account with no admin rights; greetd starts Sway as `kiosk` at boot; two Vivaldi app windows
  (kiosk monitor and TV) kept open and full screen; placeholder pages until the app exists; no sleep; GRUB doesn't
  wait after a power cut.
- **Build choices (Claude Code):** greetd instead of GDM, because GDM started its own login screen ~10 s after
  auto-logging in Sway and took the display. Windows are placed by process ID, not page title, because at boot the
  windows appeared before their titles loaded and the title rules lost the race. GDM stays installed, disabled.
- **Not yet tested:** a TV on the second output; the TV output name (`HDMI-A-2`) is a guess until then.
- **Docs updated:** `SYSTEM-STATE.md` (kiosk session), `kiosk-plan.md` (build status, the build).

## 2026-12-15 (Tailscale SSH): check mode off, Tailscale SSH on for the media PC
- **Joel:** changed the tailnet's SSH policy from "check" to "accept" and asked to leave Tailscale SSH on. The media
  PC runs Tailscale SSH again (`ssh mediaroom` from the booth, no browser login). Replaces "Tailscale SSH turned off"
  in the media PC installed entry below. Key-only OpenSSH stays as the local-network fallback. Trade-off noted to Joel:
  with "accept", any signed-in device on his tailnet can open a shell on these machines without re-authenticating.

## 2026-12-15 (media PC installed): Ubuntu beside Windows, done remotely
- **Done (Claude Code, as Joel decided earlier today):** the Windows user folders were backed up to the NAS and the
  copy checked by hash (294 GB, identical); Videos, Downloads and the Recycle Bin were deleted from Windows; Windows
  was shrunk to 285 GB (38 GB free); Ubuntu 26.04.1 was installed into the freed 214 GB by Ubuntu's own installer,
  run unattended over SSH from an answers file (`autoinstall.yaml`), with Windows kept in the boot menu. The stick's
  boot signature was cleared as the install's last step so the BIOS skips it. The NAS login reached the media PC
  only after Joel confirmed it a second time (Claude Code's safety check had stopped the first try).
- **Admin:** `mediaroom` with passwordless sudo and key-only SSH from the booth. Tailscale approved by Joel
  (`mediaroom`, 100.65.40.118). Tailscale SSH turned off: the tailnet's SSH policy puts it in "check" mode (browser
  login every few hours), so admin is OpenSSH over the tailnet with the booth's key (`ssh mediaroom` from the booth).
  Replaces "Tailscale SSH" in the set-up entry below.
- **New:** `media-room/SYSTEM-STATE.md`, the truth about the media PC (hardware, disk, access, NAS, the stick).
- **Docs updated:** `kiosk-plan.md` (build status), `media-room/AGENTS.md`.

## 2026-12-15 (media PC install): what the PC is, the disk, the backup, admin control
- **The PC:** ASUS Z97-A/USB3.1 board, Intel i7-4790K (4 cores, 8 threads), 16 GB RAM, one 500 GB WD Blue SATA SSD
  (SMART healthy, 4,108 hours), DVD drive. Boots in **legacy BIOS mode**, disk MBR (Windows: System Reserved, C:,
  recovery). Graphics: **two NVIDIA GeForce GT 720** cards (Kepler, `nouveau` driver; each has DVI, HDMI and VGA, so
  six outputs; 1080p offered). No VAAPI H.264 encode on them; the CPU's Intel HD 4600 might give Quick Sync if enabled
  in the BIOS (untested). USB: two separate xHCI controllers (Intel, and an ASMedia USB 3.1), so the audio interface
  and the capture dongles can sit on different controllers.
- **G2 first result:** whisper.cpp `small.en`, 8 threads, nice 15, on 30 minutes of a sermon: **405 s (4.4× real
  time)**. Target met (well under 30 min). The GPUs won't help whisper (Kepler). Render test still to run.
- **Disk (finding):** Windows had 395 of 465 GB used, mostly the `Church` user's files (Videos 104 GB, Documents
  46 GB, Downloads 42 GB, Desktop 39 GB, Google Drive folders ~18 GB) plus 23 GB in the Recycle Bin: only ~70 GB
  could be freed by shrinking, not enough for Ubuntu (200 GB+) and Windows' own free space.
- **Back up and clear (Joel):** back up the Windows files to the NAS and make the space a full Ubuntu install needs.
  The NAS is a WD My Cloud Pro at **192.168.1.20** (reachable from the booth's subnet); the booth uses its
  `Soundbooth` and `Sunday Sermons` shares; `Soundbooth` is the backup target (needs a login; guest is refused). The
  backup is `C:\Users\Church` and `C:\Users\Public` as one tar file with a file list, in
  `Soundbooth/Backups/media-pc-windows-2026-12-15/`, sent through the booth's mounted share and checked by hash
  before anything is deleted. Then Videos, Downloads and the Recycle Bin (~170 GB) come out of Windows; Documents,
  Desktop and the Google Drive folders stay (deleting synced files could delete them in the cloud).
- **Administrator control (Joel):** Claude Code has administrator control of the media PC, permanently: the
  `mediaroom` account, reached by Tailscale SSH from the booth, with passwordless sudo. The kiosk screen runs as a
  separate `kiosk` account with no admin rights, so the volunteer-facing browser can't reach admin. Replaces "during
  the bench period ... M0's setup script revisits it" in the set-up entry below.
- **Docs updated:** `kiosk-plan.md` (build status, the build), runbook, `media-room/AGENTS.md`.

## 2026-12-15 (media PC set-up): set it up now, dual-boot, Tailscale SSH, the booth subnet's NAS
- **Set up the media PC now (Joel):** the old Windows PC is set up next, at the booth (Joel is there today). It
  moves to the room and connects to the TV for testing once the room is ready. So G2 runs now, ahead of the
  demo, and M0 can be built and tested on the media PC itself instead of the old Linux laptop.
- **Dual-boot (Joel):** Ubuntu 26.04 goes on beside Windows, booting Ubuntu by default. Windows stays for demo
  Test A and the demo (PreSonus Capture), and comes off after the demo. Replaces "Ubuntu replaces Windows only
  after the demo" in the kiosk plan's G2.
- **Remote set-up (Joel):** Claude Code on the booth does the install itself over the booth's subnet
  (192.168.2.0/24): Joel prepares Windows (BitLocker key, Fast Startup off), boots the PC from an Ubuntu USB
  stick into the live session and turns on SSH; Claude Code checks the disk, shrinks Windows, installs Ubuntu
  and puts the PC on the tailnet (`mediaroom`, Tailscale SSH). It then runs the G2 tests and the setup over SSH
  while Joel does the cables, screens and listening. A network (PXE) install was considered and not chosen: it
  needs a boot server on the booth PC answering on the church network (an IT-manager question), and would resize
  Windows unseen, to save one USB stick. Not yet known: whether the 26.04 desktop installer can be driven from
  SSH; if not, Joel clicks through it with the disk already prepared. During the bench
  period `mediaroom` has passwordless sudo so this can run unattended; M0's setup script revisits it (separate
  admin and kiosk users).
- **NAS (Joel):** there is a NAS on the booth's subnet that could be used for the raw-file copies and nightly
  backups the plan already assumes. Still to find out (G3): whether the storage room reaches that subnet, and
  a share, its own account, and how much space it has.
- **Built for it:** `docs/runbooks/kiosk-pc-install.md` (Joel's steps: Windows prep, boot the stick, turn on
  SSH; then what Claude Code does), `deploy/bench.sh` (the scripted parts of G2; tried on the booth: info, a 2-minute
  render, record with a test input, whisper on a 1-minute clip at 4.3x real time on the booth's 3600X),
  `deploy/install-whisper-cpp.sh` (copied from the booth's provision script).
- **Docs updated:** `kiosk-plan.md` (build status, G2, G3, the build, next steps), `media-room/AGENTS.md`,
  repo `STATUS.md`.

## 2026-12-15 (late night): laptop through the media PC; two screens kept
- **Laptop on the room TV (Joel):** option 1, through the media PC. The laptop's HDMI goes into a second USB capture
  dongle; the kiosk shows it on the TV as the display API's `laptop` source and can record it with a take. The HDMI
  switch is not planned. Built in M5. Adds a second capture dongle (roughly $20–40, not priced) to Phase 1.
- **Kiosk monitor (Joel):** two screens, as planned. The room TV is the room's monitor for the people at the table; the
  kiosk desk keeps its own monitor for the controls (admin, PIN, room check). The Phase 1 kiosk monitor line stays.
- **Docs updated:** `kiosk-plan.md` (laptop section, room table, Phase 1, still open), `development-plan.md` (open
  decisions), `wizard-design.md`, `media-room/AGENTS.md`.

## 2026-12-15 (night): the room TV is the room's monitor; laptop hookup wanted; change requests assigned
- **Room TV (Joel):** the media PC drives the room TV directly over HDMI, and the TV is the room's monitor: what people
  at the table see (narration view, playback, recording monitor, remote guest) comes from the kiosk. This is what the
  plan already had, and it settles the italic note in the evening entry: no casting in the room either. Still open:
  whether the TV also replaces the separate kiosk monitor at the desk (Joel).
- **Laptop at the table (Joel):** a user's laptop connection is wanted; Joel isn't sure how to build it. Proposed in
  `kiosk-plan.md` ("A laptop on the TV"): the laptop's HDMI goes into a second USB capture dongle on the media PC, and
  the kiosk puts it on the TV through the display API as a `laptop` source, so the kiosk stays in charge of the TV and
  the laptop's screen and sound can be recorded with a take. The alternative is an HDMI switch in front of the TV (no
  software, but the kiosk loses the TV while the laptop is on). Joel to choose. Built in M5, with C1's capture.
- **Plain-words change requests (Joel):** yes to the recommendation. The text operations (change a title, re-run the
  write-up, fix a caption, cut or restore a range) come in M3; switch camera comes in M5.
- **Docs updated:** `kiosk-plan.md` (room TV section, laptop design, room table, Phase 1, G2, devices, build order,
  still open), `development-plan.md` (M3, M5, open decisions), `wizard-design.md` (build order), `media-room/AGENTS.md`.

## 2026-12-15 (evening): the repo becomes the master; Joel's answers on hardware, audio, render engine, AI, casting
- **Master copy (Joel):** this repo is now the master for the media room's hardware and software. The decisions log,
  development plan and wizard design moved from `docs/context/` to `media-room/docs/` and are edited here; the
  claude.ai docs for them are no longer updated. The rest of `docs/context/` (README, demo plan, render brief, mockups,
  older plans) stays as background on the room and the demo. Working rules in `media-room/AGENTS.md`: log each decision
  in the session it's made, update any plan it changes, keep build status in `kiosk-plan.md`, commit and push when a
  chunk of work is done.
- **Media PC (Joel):** the old Windows PC, running Ubuntu, for now. An Intel NUC later, only if justified (G2 results or
  load in real use). The N150 is no longer planned; the budget sheet's N150 line can come out.
- **Audio interface (Joel):** not determined. The floor is the Focusrite Scarlett 2i2 (two channels, on hand):
  everything must work with it, so M3 is built and tested on it with 2 mics. The PreSonus portable mixer and the P4next
  stay candidates for three or more mics (G1).
- **Render engine (Joel):** no preference. The build session picks MLT or editly in M0 by the trial in `kiosk-plan.md`
  and logs why.
- **AI route (Joel):** a church API key, most likely. No local-model path unless there's a reason.
- **Casting (Joel):** no casting to the church's TVs. The media PC is not a casting relay, so "which machine relays"
  is closed for the media room, and the reserved `cast/` service and the WebRTC network ask are dropped. The room TV is
  the only screen the media PC drives; its TV page, display-control API and "room busy" hold stay because the wizard
  needs them. Supersedes the casting line of the 2026-12-15 (later) entry. *Read by Claude Code as: wireless casting
  into the room isn't planned either; the laptop at the table uses the HDMI hookup. Confirmed in the night entry.*
- **Recorder chunks (Joel):** 1 minute is fine (as the third entry). Make them shorter only if CPU load shows chunking
  more often costs little; G2 measures it.
- **Booth pieces (Joel):** the booth dashboard can serve as a back-end prototype, but not as the layout model (it was
  built for diagnostics; the screens follow the mockups). Health checks are critical. The booth's Sway setup is the
  ideal base for the kiosk session.
- **Docs updated:** `development-plan.md` (open decisions, stack, health, working method, M3 on the 2i2, no `cast/`),
  `wizard-design.md` (media PC, AI route, no casting, architecture in words), `kiosk-plan.md`, `media-room/AGENTS.md`.
- **Out of date now:** the budget sheet's N150 and Display Cast Pro lines; `context/README.md` (casting, N150, local
  model, "live docs are the source of truth"); `context/demo-plan.md` is unaffected.

## 2026-12-15 (third entry): build order, power-cut limit and card reader settled
- **Build order accepted (Joel):** M0, M2, M3 widened to 1–3 mics, M5, M4, M6.
- **Power-cut limit (Joel):** a minute or a few seconds doesn't matter, so the kiosk plan's 1-minute chunks stand. A power cut may lose up to the last minute of a take.
- **UPS (Joel):** back-burner. Not in the budget sheet. The recorder can't count on one.
- **Card reader:** accepted, added to Phase 1 at $15 (estimate). Phase 1 is now $1,492–2,201 (estimate), still held to the $2,000 cap.
- **Docs updated:** the development plan (six milestones without M1, the new order, M3 and M5 scope, the repo section), the wizard design (build order) and the budget sheet.
- **Not assigned yet:** which milestone gets plain-words change requests. The wizard design had them in Phase 1; no milestone names them.
- **Out of date now:** the council brief's Phase 1 cost, by $15.

## 2026-12-15 (later): sermon podcast settled, publishing, casting plumbed, repo plan
Carried over from the repo session (`media-room/docs/kiosk-plan.md`, commit 752e43a).
- **Sermon podcast (Joel): the booth wizard stands.** Sunday sermons publish to Spotify for Creators from the booth (built: soundbooth repo `docs/planning/sermon-podcast-wizard.md`). M1 is dropped from the media room plan; the wizard design's Pilot A is superseded. Resolves the open conflict in the entry below.
- **Publishing (Joel):** everything from the media room, podcasts included, goes to Subsplash through the admins, as designed. Two podcast destinations is a known fragmentation; putting media room podcasts on the church's Spotify would mean rebuilding that account as an RSS target, which isn't necessary now. The wizard's package stays destination-neutral (media file plus one metadata file) so this can change later.
- **Casting (Joel):** not an immediate need, but plumbed in partially so the path exists: the room TV page is a receiver from day one, one display-control API, a "room busy" priority hold, a reserved casting service, and the network ask covers it. The forwarder, login, TV picker and other TVs are not built. Whether the media PC relays to the building's TVs (README) or a dedicated server does (repo casting plan) stays open.
- **Code:** the `media-room/` folder of the soundbooth repo; the context pack lives at `media-room/docs/context/`; the repo-side build plan is `media-room/docs/kiosk-plan.md` (hardware gates G1–G3, deployment steps).
- **Build order (proposal):** M0, M2, M3 widened to 1–3-mic audio (conversation audio plus Record my voice: the recorder is the same code), then M5 (conversation video, add media), M4 (media video), M6. Gets podcasting, leadership's interest, first. *(Accepted the same day; see above.)*
- **Added to hardware (proposal):** a small UPS for the media PC and mixer (about $60–90, estimate) and a card reader (about $15, estimate). Not in the budget sheet until accepted. *(Same day: card reader accepted, UPS on the back burner.)*
- **Open: how much a power cut may lose.** The development plan's M3 test allows "the last few seconds"; the kiosk plan records in 1-minute chunks and allows up to 1 minute. Not decided. The proposed UPS would make it rare either way. *(Settled the same day: up to a minute is fine.)*
- **Out of date now:** the development plan's M1, its milestone order and its repository section; the wizard design's Pilot A and its build order.

## 2026-12-15: code goes in the soundbooth repo, demo cameras, sermon podcast overlap
- **Repository (Joel):** the Claude Code project is creating a media room subfolder in the private soundbooth repo, `joelgraff/bethel-soundbooth-preliminary`. This settles the development plan's "Repository host" question for now and replaces its separate `mediaroom/` repository. The subfolder wasn't on GitHub yet when checked today.
- **Demo cameras (from the demo doc, marked settled by Joel on Dec 15):** his DJI Osmo Action (wide) and iPhone SE (angle), each recording its own file, synced by a clap. No capture gear needed. Demo doc: https://claude.ai/artifact/AMAzppdoVNNT6QZ6EzmmLY (gear, run card, mixer test). The council brief and the development plan gained a demo section the same day.
- **Context pack:** this log, the README, the render brief, the wizard design, the development plan, the demo plan and the kiosk mockups were exported for the Claude Code project. This log stays the master; the repo copies are snapshots.
- **Open conflict: two sermon podcast plans.** The soundbooth repo's `docs/planning/sermon-podcast-wizard.md` (Dec 8, findings Dec 13) makes it a booth feature: an operator confirms each step on the booth PC, ffmpeg renders, and a person uploads to Spotify for Creators. Milestone M1 here has it unattended: NAS folder, Auphonic, package emailed to the Subsplash admins. Not decided which one stands. *(Resolved later the same day: the booth wizard stands; see above.)*
- **Out of date now:** the development plan's "Repository and tech stack" section and its "Repository host" question; possibly M1 and the wizard design's Pilot A, depending on the conflict above.

## 2026-12-09: leadership response, demo first (proposal)
- **Leadership response (Joel):** generally well received and called "innovative." Joel had hoped to tie it to current ministry needs, but leadership's interest centers on podcasting. Working assumption: podcasting is the need to demo.
- **Next step: a demo** before the kiosk software or the full room remodel, which are too big for the short term. Joel can set up now: kiosk computer, TV, panels, audio gear, cameras, lights. The demo is the first step of the Pilot (on-hand gear), not a new phase.
- **Three demo uses (proposal), all on the table set so the room never changes mode:**
  1. **Round-table conversation** (2–3 people, video): the anchor. Record a real short episode, e.g. the pastor and a Bible study leader on this week's passage.
  2. **Solo devotional or announcement** (1 person, 2–3 minutes, to camera): weekly content one person can make alone.
  3. **Remote guest** (missionary on the TV via video call, recorded into the conversation): ties to missions. Stretch, needs a mix-minus on the mixer. Fallback: "one recording, four outputs" (full video, audio podcast for Subsplash, two short clips).
- **Software is faked for the demo:** a laminated run card replaces the kiosk; Joel does post-production by hand (Auphonic plus a quick edit) to show what the automated pipeline will produce. Show raw versus finished side by side.
- **Minimum setup:** clear only the set end and the walkway; hang the 8 panels per Option B; 3 dynamic mics into the PreSonus mixer; C1 wide plus one cross-angle; 2 stand lights matched to about 5,000 K, shutter at 1/60; OBS recording; TV as a confidence monitor. Spend within the Pilot's $0–200 (estimate).
- **Biggest risk:** the PreSonus mixer's USB multitrack on Ubuntu is untested. For the demo, the Windows PC can run as-is with PreSonus's own software; Ubuntu comes later. Test first.
- **Waiting on:** which cameras are on hand (camcorders with HDMI, webcams or phones), which decides the capture path; the mixer model.
- **Out of date now:** the council brief (no demo step); the development plan (the demo sits before M2 and uses manual post-production); the budget sheet if demo items are bought; project instructions still name the old 1A/1B/2 phases.

## 2026-12-02 (night): use cases, kiosk home screen, development plan
- **Use cases (Joel):** the older use cases are still valid. They become the kiosk's home-screen tiles, each running on one of three underlying routes:
  - Have a conversation (podcast, Bible study companion, pastor Q&A) → podcast route.
  - Record my voice (voiceover, devotional, reading) → audio route.
  - Record a performance (singing, skit; audio, video optional) → audio route plus cameras.
  - Make a video from photos and clips (narrated slideshow, memorial, trip video) → media video route.
  - Add media to a recording (photos or clips over a finished podcast) → storyboard on an existing project.
  - The home screen also has My projects, Help and the status light.
- **The three routes (Joel's description):**
  1. **Media video:** videos, images and audio made into a video, with title cards at the start, the end or anywhere between; the creator records narration to go with it. Main work: identifying and sorting the media, choosing title cards and where they go, timing media to the audio, transitions and effects.
  2. **Audio:** a simple recording with post-production.
  3. **Podcast:** with optional media; the same technique adds media to a podcast after the fact.
- **Storyboard, not a timeline (proposal):** one project file shared by all routes; AI drafts it (sorting by photo date and location, grouping by content, flagging duplicates and blurry shots, suggesting title cards, timing visuals to narration); the volunteer adjusts it in a storyboard of ordered cards.
- **Storyboard, editly and Canva are not three equal options.** editly and MLT are engines with no screen; they sit behind the storyboard and are never shown to volunteers (choice to be settled by a trial in M0). Canva is a separate web editor the wizard can't control. The media-video tile offers two doors: "Build it for me" (storyboard) and "I'll design it myself in Canva" (the wizard still sorts media, cleans narration and writes card text, hands over a download bundle, and takes the Canva export back for archiving and the admins). Apply for Canva for Nonprofits (free Canva Pro, up to 50 users).
- **Diagnostics (Joel: robust problem handling is crucial):** one set of health checks feeds a status light on every screen, an admin screen behind a PIN (service restarts, job queue, logs, full self-test, send diagnostics to Joel) and a daily email digest. Same pattern as the planned soundbooth dashboard, so the health module can be shared.
- **Development plan:** new doc https://claude.ai/artifact/AEE8xAUjGhWgZUHYMwqjcf. Robustness first; milestones M0 Foundations, M1 Sermon pipeline, M2 Kiosk shell and diagnostics, M3 Record my voice, M4 Media video, M5 Conversation and Add media, M6 Performance and multi-camera, each with a "done when" test. It also has a failure table (detection, automatic response, what the volunteer sees), the repo layout and stack, five kinds of tests, deployment and rebuild, a working method with a definition of done, and open decisions (kiosk hardware, render engine, AI route, repo host, second maintainer, mixer).
- **Docs updated:** wizard design doc (home-screen table, two doors, step 1, scope guardrail rule 1, diagnostics paragraph, "Scope guardrails" section added earlier the same night).
- **Out of date now:** the planning doc's Use cases and Kiosk interface sections (no home-screen tiles, two doors or status light); the planning doc snapshot; the budget sheet if Canva Pro is approved (free, but worth listing).

## 2026-12-02 (later): Joel's answers on the wizard design
- **Approval:** creators approve their own projects. Designated admins decide what gets published to Subsplash and upload it. This replaces the single-approver step in the entry below.
- **Subsplash API:** it exists but is enterprise-level at about $800/month (Joel). Not an option, so the admins keep uploading by hand.
- **Cloud AI:** acceptable if needed; the church would rather use an AI subscription. However, Claude Code's legal page says products and services built for other people should use API-key authentication, and third parties may not route requests through Pro/Max credentials on their users' behalf. So the wizard uses a church API key with a low spending limit, or a local model on the media PC (to test). Joel's own subscription stays for building the app and for his manual fixes.
- **Release form:** a digital form inside the wizard.
- **PreSonus mixer:** an older portable model with USB (exact model not confirmed). Test its multitrack USB on Ubuntu.
- **Wi-Fi:** can be set up, so phones can reach the wizard.
- **Transcripts:** whisper.cpp or Auphonic, either is fine.
- **Joel's experience:** he used Claude to build a video from iPhone selfie clips (transitions, intro and exit cards, channel balancing for an off-center voice). Takeaway: those are ffmpeg recipes. AI helps write them once and the wizard reuses them, so at run time AI only handles write-ups and change requests.
- **Kiosk hardware:** Joel has an old Windows PC with a strong processor to evaluate as the Ubuntu kiosk, instead of (or before) buying the N150. Criteria: fan noise in the room, two display outputs, USB for the mixer and capture, RAM, and a GPU for whisper and a local model. Specs pending.
- **Next:** a prototype app Joel can test (scope to be agreed).
- **Docs updated:** wizard design doc (people, approval, touchpoints, AI engine, diagram labels).
- **Out of date now:** the budget sheet (no LLM API line; the N150 line changes if the Windows PC is used) and the planning doc's Software stack row "LLM API (provider to be chosen)".

## 2026-12-02: software stack and production wizard (proposal)
- **Goal (Joel):** a wizard that steps a volunteer through a media project and produces it with AI and open-source tools, keeping human involvement as low as is feasible.
- **Software stack (proposal):** Ubuntu throughout, mostly free and open source.
  - Kiosk: Sway plus a browser in kiosk mode.
  - Wizard: own Python web app with SQLite and systemd.
  - Audio capture: own script writing one WAV per mic. PreSonus Capture and Studio One don't run on Linux; the mixer's USB multitrack on Ubuntu still needs a test.
  - Video capture: OBS Studio as a Flatpak for C1 (OBS 33 dropped .deb packages for Ubuntu 24.04). In Phase 2 the ATEM ISO records on its own; ATEM Software Control needs a Windows or Mac laptop for setup.
  - Processing: Auphonic API (multitrack cleanup, sync, automatic cutting of silence, filler words and coughs, which now works on video too), whisper.cpp, ffmpeg, auto-editor as the local fallback, and an own camera-switching script driven by the per-mic tracks.
  - LLM API (provider not chosen) for write-ups and plain-words change requests, limited to a fixed set of edit operations.
  - Kdenlive, Shotcut, Audacity and Ardour for Joel's manual fixes only.
  - Paid: Auphonic only (about $132/yr, already in the budget). LLM API cost not yet estimated.
- **Wizard flow (proposal):** start, bring content, consent, room setup with automatic level and camera checks, record, produce (unattended), review on a phone with plain-words changes, approve and deliver. Automated QC (loudness, clipping, dead air, black or frozen frames, caption check) and an LLM content screen (children's names, private prayer or health details, contact info, possibly copyrighted music) run before anyone looks.
- **Human touchpoints kept:** the creator (content, recording), one approver (project rule), the Subsplash admin (Subsplash only documents manual dashboard upload), and Joel for failures. Options to shrink them: tape-marked mixer gains, optional creator review, self-approval for trusted roles (church decision), and asking Subsplash about an API. *(Later the same day: creators approve their own projects; the Subsplash API is out at about $800/month.)*
- **Build order:** Pilot A, the sermon podcast through the Auphonic API with an approval email and a Subsplash package; Pilot B, wizard v0 on the old laptop with the mixer; Phase 1, the N150 kiosk with the slideshow, VO and script view, LLM write-ups, QC, consent and C1; Phase 2, ATEM ingest, auto camera switching and Kdenlive export. *(Superseded by the development plan's M0–M6 milestones.)*
- **Docs:** new design doc https://claude.ai/artifact/PLPRRbuWfJUPxU3d1ooMf1. A "Software stack" section was added to the live planning doc (before Kiosk interface).
- **Out of date now:** the planning doc's Kiosk interface section (it has no consent step, automatic checks or review screen) and its post-production diagram (no LLM change requests or QC step). The `claude/media-room-planning-doc.md` snapshot has neither the software stack nor the wizard.

## 2026-11-30: gear on hand, new phases, Subsplash, council brief rework
- **Gear the church already has (Joel):** a 2-channel Focusrite USB interface, a portable PreSonus mixer (8/12 channel), plenty of spare mics, an old Linux laptop that can stand in as the kiosk, and a TV that can come from an unused room.
- **Phases redefined (supersedes 1A/1B/2):**
  - **Pilot (6 months):** on-hand gear only. About $0–200 for cables, stands or adapters if needed.
  - **Phase 1:** gobos and door seals, mic arms, headphones, N150 mini PC with kiosk monitor/keyboard/clicker, TV wall mount and laptop hookup, script tablet mount and pedal, camera C1 with capture, 2-light kit. $1,477–2,186, held to a $2,000 cap.
  - **Phase 2:** ATEM Mini Pro ISO, cameras C2 and C3, ceiling mounts, HDMI runs, SSD. $1,065–1,359.
  - **Optional:** P4next recorder (only if the PreSonus mixer is too complex for volunteers), microSD, Display Cast Pro, church-owned tablet, grid clamps.
  - **Maintenance:** Auphonic about $132/yr plus about $50/yr of spares.
  - All figures are estimates; the budget sheet is updated to match.
- **Publishing:** finished media can be published on the church's Subsplash site, which is also reachable in the church app. Per Joel's FAQ edit, media goes to a site admin to review and publish. This is the publish target for the post-production pipeline: the approval step hands files to that admin. Not yet designed.
- **Council brief reworked:**
  - Joel's new intro (room adjacent to the kitchen, previously the young moms' Bible study room).
  - The "How it helps" table is now a bullet list, plus a Subsplash line.
  - New three-step cost table, and maintenance costs.
  - "Questions" renamed FAQ.
  - Joel also edited the FAQ answers and the "asking for today" section directly, and removed the presenter notes.
- **Out of date now:** the live planning doc (equipment list, phases, budget, publishing target); project instructions (phase names); README status.

## 2026-11-29: ceiling lights (Joel's photos from the two set-wall corners)
- **What's there:** recessed 2x4 troffers with prismatic lenses in the dark-brown 2x4 tile grid, cool white (about 4,000–5,000 K by eye). Through the lenses you can see bright bands that look like linear tubes (2–3 per fixture). Joel confirmed: four fixtures, LED, one switch (details below).
- **What it means for video (proposal):**
  - The troffers stay on as soft overhead fill. The two stand lights are the key and set the look.
  - Set the stand lights' color temperature to match the troffers (bi-color panels go to about 5,000 K), so skin tones don't go two colors.
  - Lock the camera shutter at 1/60 (30p) or 1/120 (60p) to avoid 60 Hz flicker banding from tubes.
  - Frame C1 below the ceiling line so a lit lens isn't in the shot.
  - Audio-only sessions are unaffected: the lights made no measurable noise difference in this room.
- **Mounts:** C2 and C3 clips, and any later grid light clamps, must land on the grid tees, not on a troffer frame.
- **Joel's answers (same day):** LED, four fixtures, all on one switch. Tile counts from the door wall are 1, 2.5 and 4. From the set wall they are 3, 1, and 0 / 2 (two fixtures in the last row). The fixtures' long sides run parallel to the door wall (confirmed), so the tiles are 2 ft along y and 4 ft along x. Approximate spans:
  - **L1:** x 3'1"–7'1", y 2'–4'.
  - **L2:** x 11'1"–15'1", y 5'–7'. It covers the kitchen-side half of the table: high front light on the back seat.
  - **L3:** x 15'1"–19'1", y 8'–10'. It's against the set wall, so it's top/back light on the back seat and side seat 2, but not on side seat 1.
  - **L4:** x 7'1"–11'1", y 8'–10'.
- **Decisions (proposal):**
  - The troffers stay on as fill, since one switch means all or nothing. The stand lights must be brighter than the troffers.
  - **C2** moves to about x 7'1", y 10'8", and **C3** to about x 11'1", y 4'2". Both go onto grid runners, about 1 ft from the earlier spots, so they don't clip onto a fixture or a mid-tile.
  - If the top light from L2 and L3 looks uneven on video, a later option is a second switch for those two (electrician, cost unknown).
- **Walls confirmed by Joel:** door wall painted cinder block; kitchen wall drywall; back and set walls wood paneling. This matches the render brief.
- **Drawings updated (same day):** both storage-room boards and the three shareable PNGs now show the ceiling lights (dashed yellow), C2 and C3 at their new spots, and the VO script tablet and pedal. All four lights are now in the cutaways too (2026-11-30, at Joel's request). L1, near the kitchen-door corner, has dashed drop lines to its floor footprint so it reads as overhead. The plan views also gained the TV, with C1 above it; they had still shown C1 on the floor at the old spot.
- **Out of date now:** the live planning doc (lighting says the overheads are off when recording; the equipment list has no script display).

## 2026-11-24 (later): church context and anchor use
- **Church size (Joel):** about 170–200 attending, one Sunday service, weekly Bible studies.
- **Framing for the pitch:** a dedicated media room is uncommon at this size (most church studios found are at larger churches or have a specific community mission). This church is well above the U.S. median congregation (about 70 weekly in 2025) but has no staffed media department. The pitch: uncommon, but cheap and tied to existing ministry.
- **Proposed anchor use:** a weekly Bible study companion (recorded lesson or short follow-up) so the room is booked every week. Secondary: devotionals, pastor Q&A, missionary updates, announcement videos, testimonies, member media projects. Community use later. Not yet confirmed with study leaders.
- **Updated the same day:** project instructions (Joel pasted new text) and the ministry council brief. The brief changes: media production in "The idea"; a church-size paragraph; Bible study and member-video rows; Phase 1 at $1,560–2,170 with a donated TV (a new TV adds about $250–300), held to a $2,000 cap; Phase 2 at about $1,500–2,000; a "Do other churches our size do this?" FAQ; "classroom next door" changed to "purple-wall classroom" (location not verified).
- **Correction:** Phase 1A with a donated TV is $1,560–2,170, not the $1,570–2,090 said in chat earlier.

## 2026-11-24 (later): script display for voiceover and narration (proposal)
- **Gap Joel found:** VO talent needs to see the script; the TV isn't the right place for it in booth mode.
- **VO booth:** a tablet on a mic-stand clamp mount, just below and slightly to one side of the mic, tilted back so it doesn't face the capsule. It runs in dark mode with notifications off, and a silent Bluetooth foot pedal turns pages. That means no paper rustle and no reaching for the screen mid-read.
- **Script source = the kiosk.** The script is uploaded with the project. The N150 serves a simple "script view" web page (large text, one page or paragraph at a time, pedal advances), so any tablet with a browser works: church-owned or brought from home. This is a software item, with no hardware cost.
- **Table mode:** the narration view on the TV adds the current slide's script line (like speaker notes). The TV sits right under C1, so narrators reading it keep a near-camera eyeline. A beam-splitter teleprompter on C1 isn't needed now; it's a later option.
- **Costs (added to the budget sheet):** in 1A, a tablet mount at $40–82 and a pedal at $46–100 (quoted). Optional: a church-owned tablet, iPad A16 at $350–449 (quoted) or Android at about $150–230 (estimate). Phase 1A is now $1,812–2,468 and Phase 1 $2,257–3,078 (estimates).
- **Out of date now:** the VO booth cutaway and legend (no script tablet shown), the render brief, the live planning doc (equipment list, kiosk flow needs "upload script" and the script view), and the README budget line.

## 2026-11-24 (later): updated cost estimate
- **Budget sheet (new source of truth for costs):** https://claude.ai/artifact/AgAc4X7e6gorJuzqSzM5rZ. November 24 web prices; each line is marked Quoted (a current listing) or Estimate; tax and shipping are not included.
- **Phases (all totals are estimates):**
  - **1A, audio, room and screen,** $1,726–2,286: P4next recorder, 3 dynamic mics with arms and cables, 4 headphones, DIY gobos (2 bags of Rockwool plus frames), door seals, N150 mini PC with kiosk monitor, keyboard and clicker, 55" TV with a tilt mount, laptop hookup, power strips. The 8 existing panels cost $0.
  - **1B, video basics,** $445–610: camera C1 (a camcorder with clean HDMI), its mount, a USB capture dongle, and a 2-light LED kit.
  - **Phase 1 total** $2,171–2,896; with 10% contingency $2,388–3,186.
  - **Phase 2, multi-camera,** $1,065–1,359: ATEM Mini Pro ISO, cameras C2 and C3, ceiling mounts, HDMI runs, recording SSD.
  - **Optional** $313: Display Cast Pro and grid light clamps. **Recurring:** Auphonic $132/yr.
- **Phase 1 is now over the $1,000–2,000 ask.** The TV is bought instead of assumed donated, and a camera and lights were added for media production. Levers: TV donated (−$248–300); move 1B to Phase 2 (−$445–610); 3 headphones instead of 4; cheaper dynamic mics. With the TV donated and 1B deferred, Phase 1A is about $1,480–1,990 (estimate). Which levers to use is not decided.
- **Superseded:** the "media additions about $300–450" line in the entry below.
- **Out of date now:** the live planning doc's budget table (Phase 1 ~$1,560–2,160, TV assumed donated); the README status budget line; the council brief's cost line.

## 2026-11-24
- **Fourth use case: media production.** Someone brings images and/or video clips and turns them into a narrated slideshow or video: upload the media, choose title cards and transitions, ask for audio fixes (channel balancing, noise reduction), narrate, then get the render by cloud link or at the kiosk. The pipeline's details are separate from the room; this entry covers how the room serves it. Target difficulty: learnable like a moderately complex video game, more than Super Mario Bros., less than Cities: Skylines.
- **No separate layout: "table mode" = podcast + media narration.** Joel's call: media production is materially the same as the podcast setup, with the mics and cameras already in place. The room now has three physical modes: table (podcast and narration), performance, VO booth. One narrator uses the back seat; two narrators use the back seat and one side seat, both turned toward the TV.
- **Room TV on the kitchen wall,** centered across from the set (about y 6'8"), on a tilting mount angled a few degrees down so screen reflections go to the carpet. The kitchen wall is bare drywall, so the TV adds no meaningful reflection. Uses: slides and video playback for narration, a stage view of slides for podcasts, and a recording monitor. Size: 55" minimum, 65" easier to read from the set at 12–13 ft. The TV now in the large room looks smaller than 55", so probably too small. 55" 4K TVs were about $250–300 at retail in November 2026 (estimate).
- **Fixed camera mounts, no tripods:**
  - **C1** on the kitchen wall just above the TV, about 5'4" high. Narrators looking at the TV are looking nearly into the lens.
  - **C2** (about x 8'4", y 10'8") and **C3** (about x 10'0", y 4'2") clipped to the ceiling grid, each with a safety wire to the structure above. T-bar clips cost about $5; sturdier X-clamp mounts about $44 and may need support wires (estimates). The 7'3" ceiling makes their view steeper, which is fine for the cross-angles.
  - Lights stay on stands for now; drop-ceiling light clamps (about $17, estimate) are an option later to clear the floor.
- **Panel moves:** the kitchen-wall panel goes below the TV (it was behind C1's tripod).
- **Edit station:** the kiosk desk on the kitchen wall toward the back corner, past the TV. Upload, arranging, cards, transitions, audio fixes, render requests and review happen there. Nobody records at the desk.
- **Narration controls:** a handheld clicker (start, next, pause, retake) at the table; the kiosk drives a narration view on the TV (current slide or video, record light, timer, what's next). Slides record one slide at a time so a retake is one slide. When narrating over video, the narrator wears closed-back headphones for the program audio so it doesn't leak into the mic.
- **Laptop hookup** (HDMI and power) at the table, cabled along the back wall's baseboard to the kiosk. Wireless casting through the casting relay still works.
- **Cost of the media additions (estimate):** about $300–450 including a TV, plus HDMI cabling; phase not yet decided (could join Phase 2 with the cameras).
- **Drawings updated:** concept canvas "Storage room, Option B (current)" board (podcast cutaway now shows the TV, C1 above it and the ceiling cameras; legend items 9–10 added) and the performance/VO modes board. Shareable PNGs regenerated.
- **Out of date now:** the live planning doc (use cases, equipment list: room TV, mounts, laptop hookup, headphones; kiosk screens need a media production flow); the ministry council brief doesn't mention media production; project instructions still describe the old room.

## 2026-11-23 (decision)
- **ROOM CHANGED: the media room moves to the basement storage room.** Joel chose it after the clap and noise tests below. Supersedes the purple-wall classroom and "Layout 2, revised".
  - **Why:** echo about 0.5 s vs 1.8 s; unaffected by the furnace (vs +17–18 dB in the voice range); no outside wall, so the landscaper and driveway traffic can't reach it; lower hum; treatment likely covered by Joel's 8 existing panels plus a few gobos.
  - **Room swap (proposal for the church):** move the stored items into the large purple-wall room, keeping the furnace room door and the exit path clear, so the church loses no storage. The large room stays available for occasional larger video shoots.
- **Storage room geometry (Joel's tape measurements, 2026-11-23):** a right trapezoid.
  - **Door wall:** 19'1", painted block, faces the basement hallway. Two 32 in hallway doors: **D1** starts 22 in from the kitchen-wall corner and swings out into the hallway; **D2** ends 16 in from the set-wall corner and swings into the room (hinge on the set-wall side). Either can be the main entrance. Light switches beside the doors. Outlet in the middle of this wall.
  - **Back wall:** 12'3", painted paneling, parallel to the door wall. Possible outlet in the middle (not confirmed).
  - **Set wall:** 12'6", painted paneling, square to the door and back walls (this is also the room's depth). Floor vent about 2 ft from the back wall; its lever is closed and no air came out with the furnace running.
  - **Kitchen wall:** angled, about 14'3" (calculated), drywall, shared with the kitchen. A 24 in door into the kitchen sits in the corner next to D1; it swings out into the kitchen and is normally blocked, not needed. Outlet in the middle of this wall.
  - **Ceiling:** 7'3", drop ceiling with fissured tiles and fluorescent troffers. Floor: carpet. About 196 sq ft, about 1,420 cu ft (calculated).
  - **Positions convention:** x along the door wall from the kitchen-wall corner (0 to 19'1"); y from the door wall toward the back wall (0 to 12'6").
- **CHOSEN LAYOUT: Option B (set on the set wall).** One set used in three modes, guests' backs to the 12'6" paneled set wall, facing the kitchen wall.
  - **Podcast:** round table about 40 in across, centered at about x 14'7", y 6'8". Back seat against the set wall; two side seats at about y 4'3" and y 9'1". Three dynamic mics on arms.
  - **Cameras:** C1 wide straight on near the kitchen wall at about x 5'2", y 6'8" (about 12 ft from the back seat). C2 cross-angle near the back wall at about x 8'4", y 10'8". C3 cross-angle at about x 10'0", y 4'2", tucked off the walkway from D1. *(2026-11-24: C1 moves to the wall above the TV; C2 and C3 go on ceiling-grid mounts.)*
  - **Panels (Joel's 8):** 3 on the set wall behind the guests (backdrop, y about 3'8"–9'8"), 2 on the back wall (x about 10'–14'), 2 on the door wall between the doors (x about 9'2"–14'7"), 1 on the kitchen wall behind C1 *(2026-11-24: now below the TV)*. Mount 2 in off the wall.
  - **Performance (1–3):** table out, performers at the set spot in front of the backdrop panels.
  - **VO booth:** mic in front of the backdrop, 2–3 rolling gobos behind the talker. Plan to build 3–4 gobos instead of 8 gobos plus a cloud; the tile ceiling does the cloud's job.
  - **Clear in every mode:** D2's in-swing plus a walkway along the door wall from D1 to the set.
  - **Power:** set gear from the back-wall outlet if it exists (cord along the baseboard); otherwise from the door-wall outlet with a flat cord cover across the walkway, or a new outlet on the set wall later (properties commission and an electrician). C1 from the kitchen-wall outlet. Recorder and computer on one strip to avoid ground-loop hum; keep light cords apart from mic cables.
  - **Lights:** on stands at about 6.5 ft, angled down; lightweight fixtures could clip to the ceiling grid later. Overhead fluorescents off for audio-only recordings.
- **Open items for this room:** confirm the back-wall outlet; find out what heats the room and whether it stays warm in winter (properties commission); hallway door leaks (large undercut on D1's side, the big hallway grille possibly opening above the ceiling tiles; both may be the return-air path, so check with HVAC before sealing); hallway talking test with and without a towel at the gap; REW sweeps and calibrated noise in this room; clearing the stored items.
- **Out of date now:** the concept drawings' "Layout 2, revised" board (large room); the live planning doc's room section and budget; the live acoustic plan (measurements, targets and treatment stages are for the large room); `claude/media-room-planning-doc.md` and `claude/media-room-acoustics.md` snapshots. `claude/room-render-brief.md` and the README were updated for the new room.

## 2026-11-23 (later)
- **Noise test results (iPhone Voice Memos, phone at the talker seat, 2026-11-23 ~11:40–12:10):** levels in dB relative to the large room's quiet baseline (earlier lights test, furnace probably off). Every file shows the same phone noise floor at 4–12 kHz (about −75.5 dBFS), which suggests the phone's gain stayed fixed, so comparing across files is reasonable. Estimates, not calibrated levels.

  | Condition | 20–80 Hz | 80–250 Hz | 250–1,000 Hz | 1–4 kHz |
  | --- | --- | --- | --- | --- |
  | Large room, furnace off (baseline) | 0 dB | 0 dB | 0 dB | 0 dB |
  | Large room, furnace first ~30 s | +4.9 | +5.5 | +10.0 | +2.4 |
  | Large room, furnace after ~100 s | +10.7 | +13.6 | +17.9 | +5.8 |
  | Large room, furnace full blast, both floor vents open | — | +14.1 | +18.1 | +6.9 |
  | Large room, full blast, both vents closed or covered | — | +12.4 | +16.2 | +5.8 |
  | Storage room, furnace full blast, fridge off | +1.2 | −3.0 | −0.5 | −0.8 |
  | Storage room, kitchen fridge running (furnace on or off) | +10 to +11 | +3.4 to +6.1 | +0.2 to +2.2 | −0.3 to −0.8 |

  - **Furnace:** it steps up in roughly three stages over about 2 minutes (two-stage or variable-speed). At full output it raises the large room's noise in the main voice range by about 17–18 dB, and it adds 60 and 120 Hz hum (+6–15 dB).
  - **Large room floor vents:** two floor registers on the window wall, one near the exit (has a working lever) and one near the podcast table (lever doesn't close). Closing or covering both cut the furnace noise by only 2–3 dB, so most of it comes another way: through the furnace room door and wall, or from the ductwork itself.
  - **Kitchen fridge (storage room):** its compressor puts out a strong tone at about 58 Hz with a harmonic at about 116 Hz (a motor tone, just under the 60 Hz line frequency). It adds about 10 dB below 80 Hz, 3–6 dB at 80–250 Hz, and almost nothing in the main voice range. An 80–100 Hz low-cut in post removes most of it; the 116 Hz harmonic can be notched or handled by Auphonic's hum reduction. Optional: pads under the fridge or moving it off the shared wall. The fridge cycles, so recordings will sometimes catch it and sometimes not.
  - **Storage room heat:** unaffected by this furnace. Its one floor vent had its lever closed; opened, no air came out, so it isn't fed by this furnace or the duct is shut off.
  - **Correction to the clap-test hum note:** the hum "stood out more" in the storage room only because that room's background is quieter. In actual level, the storage room's 120 Hz hum is about 10 dB lower when the fridge is off.
  - **Lights:** in the large room, the fluorescent lights add faint tones at about 120 and 180 Hz (+5–8 dB over the surrounding noise); the 60 Hz hum is not from the lights. In the storage room the lights made no measurable difference.
- **Clap test results (iPhone Voice Memos, Lossless; phone across the room; 5–7 real claps per position; T20, median):**

  | Position | 250 Hz | 500 Hz | 1 kHz | 2 kHz | 4 kHz |
  | --- | --- | --- | --- | --- | --- |
  | Large (purple-wall) room, talker seat | 1.95 s | 1.77 s | 1.42 s | 1.05 s | 0.83 s |
  | Large room, center | 1.89 s | 1.74 s | 1.46 s | 1.11 s | 0.83 s |
  | Storage room, talker seat | 0.57 s | 0.53 s | 0.58 s | 0.55 s | 0.53 s |
  | Storage room, center | 0.52 s | 0.50 s | 0.51 s | 0.54 s | 0.49 s |

  - Large room matches the earlier ~1.9 s test and is bass-heavy. Storage room is already about 0.5 s, flat across the voice range, against a 0.3–0.4 s target.
  - **Rough absorption estimate (Sabine, estimate):** the storage room (about 1,420 cu ft) needs roughly 40–60 more sabins at 500 Hz to reach 0.35–0.4 s, about what Joel's 8 existing 2x4 Rockwool panels provide.
  - Below 250 Hz isn't measurable from claps; the REW corner sweep covers it.
- **Outside noise in the large room (Joel, on site):** a landscaping business next door can be heard during the day; cars on the driveway can be heard when people leave the parking lot. Both come in through the window and the exterior exit door.
- **Measurement plan:** clap test and phone noise tests done (above). Remaining in the storage room: hallway talking with and without a towel at the door gap; the room's own heat running; REW sweeps (speaker in a corner for bass, and at seated talker head height for speech) with the mic at the set, exported as 24-bit WAV impulse responses; REW RTA for calibrated noise.
- **Outside of the building (Joel's photos):** the large room's window wall faces the back driveway; the furnace room, three AC condensers and a downturned galvanized hood (probably the furnace's outside combustion-air intake) sit behind its coat-rack wall. Several white PVC pipes on the roof may be furnace or plumbing vents; not confirmed.
- **Large room's coat-rack wall door is the furnace room ("Furnace Room 2"),** swinging into the large room. If the large room becomes storage: keep the furnace door's swing plus about 3 ft in front of it clear, and nothing is stored in the furnace room itself.

## 2026-11-23
- **Worship album (proposal, not decided):** worship leaders doubt the media room can record album tracks. Proposed hybrid: record the full band live in the sanctuary on the StudioLive 32SX (multitrack over USB), do vocals and overdubs in the media room's booth mode, and hire an outside engineer (possibly the leaders' friend's studio) to mix and master. Start with a one-song pilot. Music use needs extra treatment plus ~$650–900 of extra gear (estimate), outside the Phase 1 ask. Doc: https://claude.ai/artifact/XRD9nXb8M47M3K1V7NouuG. "No band in the media room" still holds; the band records in the sanctuary.

## 2026-11-22
- **Permanence:** ideally a fully dedicated room; realistically mostly dedicated (set stays, floor may need to clear occasionally).
- **Format priority:** one round-table podcast setup. Seats 3 people, occasionally 4, with no more than 3 mics.
- **Studio zone:** for voiceover, singers and performers, 1 to 3 people. Mainly audio, but video of performances is wanted too. Nothing loud; no band. A closed, condenser-mic VO booth is wanted but will see much less use.
- **Camera switching:** record every camera separately on the video switcher and auto-cut afterward from the recorder's per-mic tracks (wide shot on crosstalk). A live volunteer operator may be added later.
- **Cameras:** three: one wide straight on, two cross-angle. No fourth camera.
- **Existing panels:** 8 DIY 2x4 ft panels, 3.5 in Rockwool, light beige duck cloth in slightly different shades. Treat the cotton with flame retardant; check that the cloth passes air; mount 2 in off the wall.
- ~~**CHOSEN LAYOUT: Layout 2, revised (one set, three modes)** in the 26 x 13 x 10 ft purple-wall classroom, with 8 gobos and a cloud, est. $600–950 treatment, Phase 1 roughly $1,660–2,310.~~ Superseded 2026-11-23: the media room moved to the storage room (Option B, above).
- **Drawings:** canvas https://claude.ai/artifact/Dfnb1P4tHJarQYCc2apboZ. "Layout 2, revised" and all earlier boards are for the large room and are superseded.
