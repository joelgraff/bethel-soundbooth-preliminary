# Soundbooth Project — Cross-Session Status

Updated: 2026-12-17 (livestream one-time start now survives shutdown; Christmas Eve start moved over); previously 2026-11-22 late (ch 21 verified at the board + trim set, 32SX fully mapped in `docs/mixer-channel-map.yaml`, architecture-docs design + signal-chain reconciled, PipeWire packages held); previously 2026-11-22 (ch 21 speech cancellation found + fixed in repo; board recorder failure); previously 2026-11-15 (camera widget centred after boot; continuity-plan doc gaps); previously 2026-11-08 (system analysis follow-through; earlier: capture audio wedge + xrun check); previously 2026-10-25 (operator clarifications); previously 2026-10-18 (cockpit/stream/PTZ session; see the 2026-10-18 section). Previously: 2026-10-04 night (remote follow-ups; see first section). Earlier: (handoff to remote session; graphical-session.target unit fix; widget's undecorated-launch position fixed: was landing under GNOME's top bar)


## Open items (current; keep this list short and true)

- [ ] **Scheduled start no longer waits for the camera (operator, 2026-12-22; INSTALLED 05:50, 26/26 suites).** `livestream-autostart.sh` starts the stream
      at once (weekly and one-time); the 20-min wait, its settings and its "camera never answered" alert are gone. Without
      camera video you get "Camera lost - stream still live" ~2 min in; after 2 h live that still ends the stream (unchanged).
      New test `livestream-autostart-test.sh`. First real run: Thu 2026-12-24 16:56 (one-time start). The intro video
      (`docs/video/`) still says "as soon as the camera answers"; fix at the next re-render.
- [ ] **Camera wake / standby over the network (operator, 2026-12-22; INSTALLED 06:10, 27/27 suites, wake + standby run on the real camera).** Widget button **Wake camera** / **Standby**,
      `camera-power.py on|standby|status`, automatic wake from 25 min before every scheduled start, and the "Ready" alert now
      reads the camera's power state (it only pinged, so standby looked fine). Details: SYSTEM-STATE "Power over the network".
      **Watch on 12-24 ~16:32-16:41:** journal `booth-preflight` says "camera is on" and the alert says "✓ Camera on". An
      "IR No. 1" label showed right after one wake and was gone ~30 s after the next.
- [ ] **System analysis 2026-12-21: four fixes INSTALLED ~23:20 (25/25 suites, health 60/0/0); leftovers below.**
      Done: (1) "Board USB not connecting" alert: the 12-20 version would have sent ~24 a day midweek (board off = ~1400 bridge
      retries a day). Now only while the ATEM is on or in the livestream window, 5 tries in a row, once per outage;
      `booth-alert-watch` restarted, so it is loaded. (2) **Tiles floating / hidden (12-20 item 2):** likely the bar's Hide + Windows
      buttons (reproduced headless; who pressed them is not logged). Hide now refuses the booth tiles, Windows restores one as a
      tile, and Super+Shift+L can bring back a hidden tile (it failed before). (3) Dashboard: unit states cached 2 s
      (`get_status_cached`, pollers only); user `systemd` 15.6% -> 5.7% of a core. (4) Preview frames sent from one read (149
      "Content-Length" crashes since 12-11).
      **Left:** journal holds only ~10 days at 300M (bridge retries = half the lines; ffplay wakes `org.gnome.ScreenSaver` every ~30 s:
      try `SDL_VIDEO_ALLOW_SCREENSAVER=1`; no back-off on `ffmpeg-capture`); backups (last config archive 2026-07-12, same disk,
      omits `~/.config/{soundbooth,sway,waybar,freeshow}`). Stale below: `companion`/`testuser` accounts are gone; health finds
      FreeShow Primary/Stage.
- [ ] **Sunday 2026-12-20 service: five things found (USB, layout, internet/Facebook; RemoteShow is the item below).**
      1. **Board USB (done, alert added):** PC rebooted 08:25; the 32SX did not enumerate until 08:51:56 (`error -71` x2 on 3-1) and
         `presonus-foh-bridge` crash-looped 30x (`Broken pipe`) 08:22-08:52, then underran; operator rebooted the PC 09:22:03 and it was
         clean after (clock valid, no USB errors). Known 32SX fault; trigger not visible in the logs. **New:** `booth-alert-watch.sh`
         alerts "Board USB not connecting" on the bridge's 5th restart (test added). Reworked and loaded 12-21 (see above).
      2. **Sway panels wrong after the 09:22 reboot (partly fixed, cause not proven):** `sway-booth-layout.sh` ran at 09:23:20 with no
         error, yet FreeShow's main window and the Claude terminal ended up floating over the tiles and the Camera widget sat in
         the scratchpad. Something floated FreeShow after the layout ran. **Fix (installed):** the rebuild now finds and tiles a
         floating FreeShow/Spotify (`floating disable`); `sway-config-test.sh` floats FreeShow first. Likely cause fixed 12-21 (see above); no
         post-login re-check yet. Operator fix by hand: Super+Shift+L. The `tools` workspace on DP-1 exists but is empty.
      3. **Internet 09:40:54-09:41:00 (8 s) and 09:41:16-09:41:19 (5 s), ISP side, router fine (`wan-watch`):** the SRT relay to
         Subsplash died 09:41:10 (`Error muxing a packet`), systemd restarted it, streaming again 09:41:36 (~26 s gap).
         The existing drop/reconnect phone alerts covered this. **Facebook did not stream properly:** the booth cannot see Facebook
         (Subsplash re-sends; see `docs/facebook-link.md`); `facebook-live-watch` is not set up (no `facebook.conf`). **Operator to
         check:** the Facebook connection in the Subsplash dashboard, and whether the Page's live video stopped at ~09:41.
- [x] **RemoteShow phones show no projects (found 2026-12-20; fix INSTALLED 09:29 that day, verified: a new remote gets all 56 projects at login).** Cause: our
      `podcast-slide-listener` (since 12-13) sent messages without its socket id, so FreeShow never marked it past the
      PIN. It is always the first remote to connect, and FreeShow 1.6.7 sends the project list without a target, checking
      only the *first* connection's PIN state, so the list was withheld from every phone (shows/slides still worked).
      Fix: listener reads the socket.io connect ack and sends `id` like FreeShow's own remote; test check added; verified live
      (with the id FreeShow returns all 56 projects). Installed with `cp audio-routing/scripts/podcast-slide-listener.py ~/bin/` + `systemctl --user restart
      podcast-slide-listener` (operator approved during service). Not a firewall problem: the phone connected the whole time.
      Also seen that morning: an orderly reboot at 09:22:03 (logind "will reboot now"; no crash/OOM; requester not logged).

- [ ] **machine-audit kit (2026-12-16): INSTALLED on both machines; baselines approved by the operator (media room 08:56, booth 09:21).**
      Booth: `--with-review` via `replicability/provision/machine-audit-booth-setup.sh` (operator, over Tailscale SSH);
      first run REVIEW 0 alerts / 3 warnings; review test wrote `~/machine-audit-reviews/latest.md`. Media room: see
      `media-room/SYSTEM-STATE.md` "Machine audit". Media room is done (taken after its upgrade,
      0 warnings). **Next:** booth needs one more `sudo machine-audit run` + `approve`: its baseline is from the 09:17 run, mid-upgrade,
      and still lists autorandr. The inventory records package names, not versions, so routine upgrades barely show. **Kit limit:** system units only; the user-level stack is not watched by it.
      **Found by the first run (to decide, nothing changed):** (1) `logrotate.service` fails nightly: `cloud-init-base`
      duplicates `/var/log/cloud-init.log` (26.04 upgrade leftover); (2) REBOOTED 2026-12-16 08:37 (operator): now 7.0.0-48, Sway tiles clean; ffmpeg-capture reports active but loops on `/dev/video0 missing` because the ATEM is off midweek (also before the reboot, last seen 12-13 18:46), not an update fault; that boot only activated the kernel already installed 12-09 — the other ~220 updates (0 security; systemd 259.9, mesa, xwayland, Vivaldi, Tailscale; pipewire/wireplumber held) — booth upgraded 12-16 (operator): only the 16 held pipewire/wireplumber packages remain, `dpkg --audit` clean. The first `apt upgrade` ran over Tailscale SSH; the tailscale package upgrade restarted `tailscaled` 09:12 and cut that session, leaving an orphan `apt` (its dpkg had finished); operator deleted the lock files and re-ran it 09:26; it completed (`dpkg --audit` clean), but the orphan kept a systemd shutdown inhibitor ("APT is installing or removing packages", mode block) so reboot was refused until it was killed. Rebooted 09:31, checked 09:32: no failed system or user units, Sway tiles clean, default sink Mixer, `dpkg --audit` clean, only the 16 held packages pending; ATEM still off (no DP-2, no `/dev/video0`). Media room: operator upgraded 12-16, checked 08:55: 0 pending, no reboot required, no failed units;
      (3) DONE 2026-12-16 (operator): helper + sudo grant removed. Was: the 2026-11-17 USB-recovery removal never applied as root: `/usr/local/sbin/presonus-usb-reset` and
      `/etc/sudoers.d/presonus-usb-reset` still installed (`sudo replicability/provision/root-setup.sh` removes them);
      (4) postgresql-17 + redis PURGED 2026-12-16 (operator; no backup kept; `postgres` account left behind, harmless; autoremove
      also took libxml2 2.9 / libicu74 / libllvm19, checked: ffmpeg, FreeShow, Vivaldi, Spotify, Ardour, qpwgraph link fine). Was: libvirt (2026-03-07), postgresql-17 + redis-server (2026-08-16; operator: likely an
      abandoned push-notification setup; alerts use hosted Pushover/ntfy.sh and no code references either); root's
      `~/.cache/ms-playwright` 1.3 GB (operator: abandoned earlier work); (5) dangling `/usr/local/{bin,sbin}/companion-*` symlinks from the Companion removal;
      (6) sshd allows passwords on 0.0.0.0:22, ufw inactive; (7) `spotify.list` and `spotify.sources` both active
      (duplicate apt source); (8) 4126 kernel "cannot submit urb" lines = USB 5-1 during the 2026-12-13 08:xx ATEM hang.
      (9) DONE 2026-12-16 09:27 (operator): `autorandr` purged (+ its deps). X11-only, no profiles, did nothing under Sway or the Wayland GNOME fallback; its udev rule started it on every hotplug and it failed `start-limit-hit` at boot. Removed from `apt-packages.txt`.
      **Fixes for (1), (5), (6), (7) and libvirt: script WRITTEN, NOT YET RUN** (operator approved 12-16; needs sudo):
      `replicability/provision/audit-fixes-2026-12-16.sh` (`--check` shows what is left, no root). ufw.conf was set to
      disabled 10-04. The firewall step opens Tailscale, 8420 and 5510 and turns itself off after 5 min unless confirmed
      with `keep-firewall`. After it runs: fix the ufw line in SYSTEM-STATE "Remote access", check a phone on the booth
      Wi-Fi reaches the dashboard and RemoteShow, then `machine-audit run` + `approve`.
      Tue 03:00 audit overlaps `apt-daily-upgrade` (Mon–Sat 03:00).
- [ ] **Media room kiosk: planning started 2026-12-15.** This repo is now the master for it: `media-room/AGENTS.md`
      (rules), `media-room/docs/decisions-log.md` (decisions), `media-room/docs/kiosk-plan.md` (**build status**, gates).
      Decided: old Windows PC as the media PC; Focusrite 2i2 as the audio floor; church API key; no casting to the
      church's TVs; 1-minute recorder chunks; build order M0, M2, M3, M5, M4, M6; card reader yes, UPS back burner.
      Nothing bought. **In progress (2026-12-15):** the media PC (old Windows PC) is being set up at the booth,
      Ubuntu beside Windows, on Tailscale as `mediaroom` (`media-room/docs/runbooks/kiosk-pc-install.md`); G2 by
      `media-room/deploy/bench.sh` over SSH. Kiosk session with seamless panels and an admin key to GNOME
      (`media-room/deploy/kiosk/README.md`). **UI (2026-12-16):** roadmap approved, look = C's layout; the UI-1
      clickable prototype runs on the kiosk (`media-room/prototype/README.md`). **2026-12-22:** analysed (healthy); automatic
      updates and a startup fix installed, restarted clean (`media-room/SYSTEM-STATE.md`, last section). **Next:** the room's network (G3), G2 (graphics: try the CPU's Intel graphics) + G1 on it; demo
      Test A on its Windows side; M0 on it.

- [ ] **CPU review 2026-12-15 (read-only, off-hours) + one fix.** Sundays 12-06/12-13: encode 1.0x, 0 drops, idle ~40% avg,
      but 09:23–09:31 (pre-service) the box sits at 6–19% idle, load ~25: capture ~500% + **FreeShow ~260%** (12-06 also
      ~450% at 09:36). **Done:** dashboard `/api/health` shared cache (see SYSTEM-STATE "Control dashboard"): dashboard
      service 74% -> 29% of a core, installed (dashboard restarted 04:12, not live). **Next, in order:** (1) FreeShow at 09:23 =
      the looping "Announcement Slides.mp4" (operator). File is light (1080p30 H.264 CB, 3.2 Mbit/s; one software decode
      = ~6% of a core, measured), GPU busy only 0–8% then, so not decode. **Likely cause (not yet proven):** the Stage
      output (DP-3, pulpit monitor) uses stage layout "worship" whose only item is `current_output`, a live mirror of
      Primary: FreeShow must grab every Primary frame and redraw it on Stage, 30x/s during a video (cheap for still
      slides, which fits ~5% normally). Test off-hours: loop the video, measure FreeShow CPU with Stage on vs off. Fix
      options after that: Stage as a plain 2nd output instead of a mirror layout, or the video at 15 fps; (2) TV leg -> `h264_vaapi` on the WX 3200 (VAAPI H.264 High encode
      confirmed by `vainfo`; stream leg stays x264 `medium`), weekday test for quality/latency/lip-sync; (3) ffplay
      `-hwaccel` + `-enable_vulkan` (present in this build, untested on Polaris), off-hours. **Unexplained:** user `systemd`
      manager ~16–18% of a core constantly (unchanged by the cache fix; ~90 new processes/s at idle); needs root `perf`
      (`perf_event_paranoid`=4) to attribute. Not worth it: power setting (already amd-pstate-epp `balance_performance`),
      a faster stream preset, the Deckard FFmpeg fork (playback-focused, LGPL-only = no libx264).

- [x] **Booth tiles came up wrong after the 2026-12-05 16:42 reboot** (FreeShow 2173 | Spotify 634 | widgets 317; cause
      unknown, no error logged). `sway-booth-layout.sh` now checks sizes, retries and logs; installed to `~/bin` the same day.
      **Checked 2026-12-06: the 08:22 boot came up right, no `wrong sizes` lines, widgets re-placed.** Reopen if it recurs.
- [ ] **Facebook link lapsed silently (~late Nov 2026; operator 2026-12-06).** Lives in Subsplash, not the booth: see
      `docs/facebook-link.md`. TO DO (operator): reconnect in the Subsplash dashboard as a Page admin, test, fill the open
      questions in that doc. Monthly reminder added to the preflight "Ready" alert (installed 2026-12-06).
      **API watcher built + installed 2026-12-06 (`facebook-live-watch.timer`, idle until `facebook.conf` exists):** operator creates the Meta app + Page token (steps given in chat; put them in docs/facebook-link.md once verified), then first real stream confirms `live_videos` sees Subsplash's push.
- [ ] **2026-12-06 service review (stream 09:23–10:33, no impact seen):** USB device `6-4` (SuperSpeed, Renesas bus 6)
      disconnected at 09:21:12 and never came back; sway logged a DP-3 page-flip failure ("busy") at 09:21:32. Identity unknown:
      ask the operator if any display/video blanked around 09:21. Also: router unreachable 25 s at the 08:22 boot; ISP drop 4 s
      at 09:09:40 (add to the wan-watch list for church IT, see priority 3 below); one dashboard "Content-Length" ASGI error at 09:20:03 (likely a dropped browser connection).

- [ ] **FIXED BY ATEM POWER RESET 2026-12-13 08:39 (operator):** .252 answers again (ping 0% loss, `atem-record.py status`
      via 192.168.2.252); USB came back 08:39:18, `ffmpeg-capture` restarted itself 08:39:20, watchdog "Capture healthy"
      08:40:30. So the ATEM's Ethernet stack had hung (cable/IP were fine). Watch for recurrence; if it does, consider a
      health WARN when the follower is only reachable via the USB fallback. Original finding:
      **ATEM Ethernet control address dead (found 2026-12-13 08:35, read-only check):** `ATEM_NETWORK_IP` 192.168.2.252 gets
      no ARP reply; the ATEM's Ethernet MAC (`7c:2e:0d:1d:10:20`) is nowhere in 192.168.2.x and no ATEM shows in mDNS. Every
      follower attempt has failed since the journal starts (2026-12-08, 19k "no answer" lines). The ATEM itself is fine: USB
      video/audio present, USB network link 172.27.13.169 answers, `atem-record-follow` connected via USB at 07:53, so
      record-to-disk still works. TO DO (operator, after service): link lights on the ATEM's Ethernet port + switch port /
      cable; if lit, check the IP in ATEM Software Control > Network (static .252 vs DHCP). (Not needed: see fix above.)

- [ ] **Sermon podcast wizard (2026-12-13): Phases 0-3 done and INSTALLED; back catalog drafted (21 episodes).**
      Doc: `docs/planning/sermon-podcast-wizard.md` (episode tables at the end); volunteer page `portal/content/podcast.md`.
      Wizard = bar **Podcast** / **Super+P** over FreeShow's slot. Drafts in `~/Recordings/podcast/<date>/` for every
      Sunday 07-19 … 12-13 except: 08-02 (Subsplash download stops before the sermon: find a 2nd part / sermon video),
      11-25 (Thanksgiving eve, no sermon). Sources: board 10-25…12-13, ATEM 08-09…11-22, Subsplash downloads (12-15,
      `~/Recordings/podcast/import/`) 07-19, 07-26, 08-16, 08-30, 10-11. All checked by whisper (start = preacher's
      first words). **Check by ear:** 10-11 (download ends mid-sermon at 1:11:13; the ATEM's 277 MB 10-11 file may be
      the missing end: switch the ATEM on and ask), 07-26 (2¾ min of closing music after "God bless": trim?),
      09-20 (communion inside, 56 min), 09-06 (ends on "Have a great week"), 11-01 (intro = series guess),
      10-11 title is the PDF's "You’re God will be My God" (Ruth 1:16 reads "your God"): fix in the wizard if wanted.
      **Operator:** upload to Spotify for Creators (or move hosting to Subsplash: 301 redirect); which device uploads?
      **Next Sunday, check:** slide log has the sermon show, `channels/.../ch24.flac` exists, prep ready ~10 min after the
      stream. ATEM FTP audio copy works (8 Sundays pulled). Nathan Kennedy intro: fixed copy in `intros/`; the
      one in `~/Music` is still polarity-inverted (renderer fixes it either way).
      AI description on hold; portal `field-guide.html` not regenerated for the new page.

_Everything below this block is a dated log. Unticked `[ ]` boxes in older entries are history: many were
done or overtaken later; check before acting on one, and move anything still real up here._

- [x] **Ch 21 trim set 2026-11-22 (operator: -4 dB at the board): speech peak -5.7 -> -10.0 dBFS (USB capture hw:3,0). Board USB capture re-tested OK 14:30 (5 s + 9 s, 64 ch, no -71). Channel map: ch 21 = PC line-in, 33/34 = stream mix; 25/26 unidentified.**
- [x] **VERIFIED AT THE BOARD 2026-11-22 ~14:20 (operator): a spoken Piper clip played to Mixer is clear on ch 21 (speech intact).
      The "STILL TO DO at the board" part below is done.**
- [x] **INSTALLED 2026-11-22 11:25 (tests 13/13, guard "verified", health `lineout` PASS, self-test PASS; next self-test 04:20)
      — PC audio into board ch 21 had been cancelling speech since 2026-10-04. STILL TO DO at the board: re-check ch 21 trim
      (louder now), play a spoken clip on ch 21 alone.** Ch 21 is
      balanced (hears L−R); PipeWire 1.6.2 made the line-out stereo-through, so centre content (speech, lead vocals) vanished.
      Found 11-22: a RightNow Media video (played in the booth browser) gave music, no speech. Fixed + hardened in the repo (committed,
      not installed): MONO loopback; `lineout-topology.sh` (live guard every 30 s, health `lineout`);
      `tests/lineout-mono-test.sh` (private PipeWire, measures real audio; fails on the old script, passes on the new; installer
      gate; `lineout-selftest.timer` boot + 04:20; phone alerts). Steps: `bash tests/run-all.sh --quick`;
      `audio-routing/scripts/install-soundbooth-system.sh`; `systemctl --user daemon-reload; systemctl --user restart lineout-fallback booth-alert-watch;
      systemctl --user start lineout-selftest.timer`; check `journalctl --user -u lineout-fallback -n 5` says "verified" and health
      `lineout` PASSes. **Then at the board: ch 21 gets its centre back (louder): re-check its trim**, and play a spoken clip.
- [ ] **Board audio recording failed all of 11-22's service** (kernel `usb_set_interface failed (-71)` on the 32SX capture; playback
      fine). Power-cycle the board (or re-plug its USB) after the service, then a short test recording. Recorder fix installed
      2026-11-22 11:25: no empty files, back-off retries, phone alert after 3 failures, reason in health. The empty 8 KB files
      from 11-22 (1059 of them, every 2026-11-22 file was empty) were DELETED 2026-11-24 (operator); the four real recordings (10-25 .. 11-15) are untouched.
- [ ] **Buy a stereo DI box with a mono MERGE/sum switch for board ch 21 (operator agreed direction, 2026-11-22; tested 14:40: the operator's 1/8" TRS-to-1/4" TS adapter passes the LEFT channel only, right is lost, so a spare mono guitar DI + that adapter works ONLY while the software mono loopback keeps the sum on the left wire; it does not retire the loopback)** — the
      permanent fix for the ch 21 speech problem; the software MONO loopback above is the interim. House audio is mono and has
      priority; the stream is stereo but PC audio arriving mono-centred in FlexMix 1–2 is acceptable (the USB return stays true
      stereo if ever needed). Needs: passive stereo DI, merge/mono-sum switch, ground lift, inputs that take the PC's 3.5 mm jack
      (RCA/3.5 mm or adapter); XLR out to ch 21 (e.g. Radial ProD2 — confirm the listing says "merge"). Not a mono DI (takes one
      side only), not a passive Y-cable (shorts the PC's two outputs together).
      Why not a software mono sum earlier in the chain: the fault is at the jack (ch 21 is balanced = left wire − right wire); any
      mono signal played normally lands on BOTH wires and cancels. The only sturdier software option is summing in an ALSA `route`
      PCM (L+R -> left, 0 -> right) with the onboard analog card taken off PipeWire's automatic handling, like the PreSonus bridge;
      judged not worth switching to before the DI arrives.
      **After the DI is in:** the default output is the plain analog jack (normal stereo) — remove `lineout-fallback` (loopback +
      guard), `lineout-topology.sh`, `lineout-mono-test.sh`, `lineout-selftest.timer`, the installer gate and the health `lineout`
      check; review the +6 dB makeup gain (the DI + board preamp should make it unnecessary); keep one health line (analog default
      output present, unmuted); re-trim ch 21; update SYSTEM-STATE audio policy and `docs/equipment-and-connections.md`.
- [x] **ntfy alerts disabled 2026-11-22 (operator)** — commented out in notify.conf (backup `.bak-20261122-before-ntfy-off`).
- [x] **Booth alerts in Telegram (live 2026-11-22 ~11:20):** bot `@BethelAV_bot` in the "Soundbooth" group; token + chat id in
      `~/.config/soundbooth/notify.conf` (backup `.bak-20261122-before-telegram`). Every booth-notify alert now goes to
      Pushover + ntfy + the group (quiet-time alerts silent, urgent ones prefixed "URGENT:"). Test message seen in the group.
      The token was pasted in a Claude chat: `/revoke` in @BotFather if that matters, then update notify.conf.
- [ ] **PRIORITIES by operational value (operator agreed 2026-11-29), from what has actually gone wrong:**
      1. ~~Camera-loss protection~~ — **done 2026-11-29** (see below).
      2. **Standby boot SSD + full disk image to the NAS** (recommended 11-17) — no quick way back if the booth PC's disk dies.
      3. **Internet resilience** — 4 short WAN drops on 11-29 before 08:00 (wan-watch log has exact times for church IT).
      4. **Hand-started / special services covered like Sundays** — live alert for hand starts installed 11-29 10:44.
      Hardware upgrades rank below these: see the next item.
- [ ] **Hardware upgrade plan — LOW PRIORITY: only for the local LLM (operator, 2026-11-29; nothing bought).** Measured during
      the 11-29 stream (09:23–10:20): CPU idle 40–49%, load 6.8–8.4 on 12 threads, CPU pressure some ~12% / full 0%, encode
      1.0x with 0 dropped frames. The CPU is not what limits the booth, and no incident so far was CPU starvation (11-08 = start-up
      timing, fixed by the boot gate; 11-25 = ATEM USB audio xruns at normal load; drops = internet; 11-22 = software wiring + board
      USB). A CPU upgrade is cheap insurance only; a GPU's booth value (moving stream encode off the CPU) isn't needed while the
      encoder keeps up. Details kept below for when the local LLM wants it. Board: **ASRock B450M Pro4** (micro-ATX, BIOS
      P10.62 2026-08-18, AM4). Now: Ryzen 5 3600X (6c/12t), ~38 GB RAM, Radeon Pro WX 3200 4 GB driving all four outputs
      (DP-1..DP-4) in the x16 slot; second long slot = chipset PCIe 2.0 x4; Renesas USB card (ATEM) in another slot. Load ~12 and
      capture ~4–5 cores during every stream.
      **1. CPU (cheap, low risk; headroom only):** drop-in Ryzen 5000 on this BIOS — Ryzen 7 5700X/5800X
      (8c, ~$130–180), 5700X3D (~$200), or Ryzen 9 5900X (12c, ~$200–250; fine on this board). More headroom for capture/encode;
      only a modest gain for a CPU-run local LLM (memory-bandwidth bound).
      **2. GPU when the local LLM should be fast (stream encode offload is not needed today):** REPLACE the WX 3200 with a 16 GB
      **AMD** card with 4 outputs (typically 3 DP + 1 HDMI), e.g. RX 7600 XT / RX 9060 XT (~$300–400). AMD keeps the same driver
      stack (Sway, FreeShow VA-API decode, DP-4 HDMI audio for the overflow TVs); NVIDIA would change all of that at once. Adding
      a second card instead is cramped (micro-ATX, slow chipset slot). Gains: 14B model ~20–40 words/s instead of 2–4 on CPU;
      GPU H.264 encode for the stream (only worth it if the CPU encode ever stops keeping up).
      Prices are rough estimates from training data — check current listings.
      **Before any swap:** read the PSU label (wattage + PCIe 8-pin; a 16 GB card wants ~550 W); full disk image to the NAS
      first; a week with no special services; keep the WX 3200 to swap back. **After:** check all four outputs + positions, DP-4
      HDMI audio (overflow TVs), FreeShow decode, capture, then `soundbooth-health.sh` and `bash tests/run-all.sh`; update
      SYSTEM-STATE hardware.
- [ ] **Local LLM — PARKED (2026-11-29).** Assessment: on today's hardware it adds little (a much weaker reviewer; the problems
      that mattered were found by measurement, not reading). Worth it only with a **24–32 GB GPU** (~32B open model): then mainly as
      the **free first tier of the Telegram bot** (read-only Q&A, nothing leaves the building) + offline fallback, review as a
      bonus; hard problems still go to Claude. Prefer a separate machine (heat/power/driver risk beside a live AV box). Better
      cross-checks now: more measurement checks; an independent `/code-review` pass on each diff before install. Original notes:
      **Local LLM as a review cross-check (operator idea, 2026-11-29; not started).** Runs CPU-only on the booth PC until a GPU
      upgrade (WX 3200: 4 GB, not supported by ROCm, drives the screens): ~7–14B open model via llama.cpp/Ollama, ~2–10 words/s,
      so overnight reports, advisory only, no power to change anything. Guard rails: never while the stream is live or in
      service windows; nice/ionice, MemoryMax ~12 G; killed if the relay starts. Candidate jobs: (1) review the day's commits
      and installs vs SYSTEM-STATE; (2) nightly log review for anything no alert covered; (3) docs-vs-live checks (partly
      better as plain scripts). Report to the Telegram group or STATUS. Open: which job first; booth PC or another machine
      (Apple Silicon Mac / PC with a GPU would run a much stronger model over the network).
- [ ] **Telegram troubleshooting bot (plan, 2026-11-22):** `docs/planning/telegram-troubleshooting-bot.md` — group sees
      investigations; rights per Telegram user ID (viewer / operator / admin) enforced in code; read tools always,
      catalog actions with button approval and a live-service rule, admin change mode. 6 questions for the steward
      at the end. Needs the Telegram bot token (pending) and a church-owned API key.
- [x] **PipeWire/WirePlumber packages HELD 2026-11-22 (operator ran `apt-mark hold`; 16 packages verified with `apt-mark showhold`). To upgrade on purpose: `sudo apt-mark unhold <same names>`, upgrade, then confirm the next morning's lineout self-test passes.** Reason: only to protect the ch 21 mono fix. Command in chat / below. Was: **Decide: hold PipeWire/WirePlumber packages** (`apt-mark hold`) so they only change on purpose? The nightly self-test
      catches a bad upgrade the morning after either way.
- [ ] **Architecture docs, "head to toe" (design note `docs/planning/architecture-docs-design.md`, decisions recorded 2026-11-22):**
      phase 1 DONE (`signal-chain.yaml` reconciled; layout baseline updated; dashboard NOT restarted so it still shows the old sheets).
      phase 3 DONE 2026-11-24: `docs/tools/gen-architecture.py` writes `docs/architecture/` (README overview, 5 component pages, 38 cable cards, SVGs);
      `link_details` / `node_details` sections in `signal-chain.yaml` hold connectors, cable, "why", make/model; checks wired into `tests/run-all.sh` (14/14).
      Many cables still have no "why" and many nodes no make/model (listed on `docs/architecture/README.md`).
      NEXT: phase 2 = booth inventory visit (photos of nameplates: SDI-to-HDMI converter make/model, Crown XLS202 + Peavey GPS 2600 inputs,
      SW5E port assignments on both switches, control-Ethernet far end, stage-box inputs); phase 3 = `docs/tools/gen-architecture.py`
      (cable cards, per-component pages); portal links LATER. Audience everyone, stewards first; Field Guide stays name-free; scope = booth only.
- [ ] **Channel map to verify at the stage (operator, later):** the whole stage-box input patch, SW5E ports, what is behind stage-left input 5 (a DI
      box, unused), ch 5 "Vocal W" is patched analog 5 but its wireless receiver arrives on AVB 24 (stage left 8): re-patch before using it.
      Wedge XLR sits in stage-left output 1 (= ch 1 solo), the wedge mix would be output 8. Open list: `docs/mixer-channel-map.yaml`
      `stage_boxes.discrepancies`.
- [ ] **PC-only fallback stream: test** (operator wants it tested). Board USB capture is healthy again (re-tested 14:30; the board re-enumerated at 14:00).
- [ ] Health check says "FreeShow Primary/Stage window not found" while Sway shows both on DP-2/DP-3 (11-22): false alarm to fix.

- [ ] **Shared-TV casting idea (2026-11-15):** plan in `docs/planning/shared-tv-casting-plan.md` (roadmap A8). Dedicated
      media server (not the booth PC) + one identical receiver per TV (Pi 5 or mini PC, one image, read-only root, CEC input
      switching) over Wi-Fi; HTTPS login at `cast.dixonbethel.com` (Porkbun DNS → auto Let's Encrypt). Pilot = conference
      room + both overflow TVs. Phase 0: CEC switch-back to the GoFanco input, Wi-Fi per TV, network layout.
      Church IT suggested **UniFi Display Cast Pro** receivers (network is UniFi): open questions (web mode WebRTC? CEC?) in the doc.
- [ ] **`replicability/provision/root-setup.sh` (new 2026-11-15):** `--check` passes as the user; run
      `sudo … --check` once to compare the root-only sudoers file. Never applied by it yet (the live box was set up by hand).
- [ ] **Delete leftover accounts (operator, sudo; any weekday):** `companion` (uid 1002) is what the 2026-11-08 cleanup
      left of Bitfocus Companion (app removed, user + `/etc/sudoers.d/090-companion_sudo` + dangling
      `/usr/local/sbin/companion-sync-udev-rules` remain); `testuser` (uid 1003, 2026-10-04) was a test account
      (operator, 2026-11-15). `sudo deluser --remove-home companion; sudo deluser --remove-home testuser;
      sudo rm /etc/sudoers.d/090-companion_sudo /usr/local/sbin/companion-sync-udev-rules`
- [ ] **Continuity plan** (`docs/planning/continuity-plan.md`): Phase 1 (accounts and credentials to church
      ownership) is untouched; gap 10 (photos, channel map, exported settings) needs a booth session.
- [ ] **Overflow TVs (DP-4, chapel / fellowship area, 2× Sony KD-70X690E) look grainy/blocky (operator, 2026-11-15).** A DP-4 screenshot
      (grim, 10:02 during the service) is clean at 3x: no blocking or grain, so it's added downstream. Were: Reality
      Creation Auto, Random NR On, Digital NR On, Motionflow Standard, CineMotion Auto. Advised Reality Creation Off,
      Motionflow Off, Sharpness down; operator changed settings 2026-11-15/16, **not yet observed**. If still blocky:
      bypass the GoFanco 4-port extender with a short HDMI cable for a minute.
- [ ] **Stream reconnect speed-up + wan-watch (installed 2026-11-15 ~16:55):** relay restarts after 2 s with back-off,
      start-up 12.4 -> 7.9 s. `wan-watch.service` running and enabled at boot (operator approved 2026-11-17; no outages logged
      since). Watch the next stream.
- [ ] **Latency test ready:** `~/bin/latency-test.py measure` with `~/Videos/latency-test-1080p30.mp4` playing full screen
      in FreeShow on DP-2 and the ATEM on that input (Camera 3); measures DP-2 -> DP-4. TV + extender part separately.
- [ ] **GNOME fallback check (operator, at the booth, weekday):** log out of Sway, pick "Ubuntu", confirm apps + outputs,
      log back into Sway. OBS (`obs-studio`) is already installed for the no-PC-fallback stream test.
- [x] **FreeShow idle CPU fixed 2026-11-17 10:30 (operator OK): ~228% -> 5%.** Cause: the AI assistant's floating
      button (bottom right, muted mic, rotating purple/cyan ring); its CSS animates `background-position` forever with a
      big box-shadow, so the main window repainted every frame (renderer ~117%, GPU-process VizCompositor ~100%; output
      windows idle). Shown only while FreeShow `settings.json` `ai.enabled` is true, and it still was although Smart AI
      was parked 2026-10-25. Quit FreeShow (its quit dialog), set `ai.enabled=false` (backup
      `~/.config/freeshow/settings.json.bak-20261117-before-ai-off`), restarted via `start-freeshow.sh`; windows back
      on booth/stage/primary. Whole box 95% idle after. Ruled out first: the decode dialog (CPU unchanged when dismissed).
      AI key in `ACCESS.json` (secrets.aiProviders): **operator decision 2026-11-17: leave it.**
- [ ] **FreeShow's decode probe fails every boot -> "Hardware video decoding is unavailable" dialog.** Operator: an
      **upstream** issue (FreeShow), not a booth fix. Evidence + draft report: `docs/upstream/freeshow-hw-decode-probe.md`
      (not filed). VA-API works (`vainfo`: radeonsi H.264 decode); Chromium says `video_decode=enabled`; only FreeShow's
      probe says `probe=false`. The dialog is cosmetic (dismissing it changed nothing).
- [ ] **FreeShow GPU process exits — being watched (operator, 2026-11-17).** 5 so far: 11-15 19:30, 11-16 15:33, 3x
      11-16 20:14-20:15; none during a service. `exit_code=512` = exit status 2 (deliberate exit, no crashpad dump); the
      GPU process logs nothing, the renderer sees "GPU state invalid"; no kernel amdgpu errors, no hotplugs. All 5 were
      while the AI button repainted every frame (off since 11-17 10:30), so first see whether they stop.
      **`freeshow-gpu-watch.service`** (new): samples GPU busy/VRAM/GTT/temp/clock + GPU-process RSS every 30 s to
      `~/.local/state/soundbooth/freeshow-gpu/gpu-samples.csv`; on each exit writes `crash-<time>/` (3 min of user +
      kernel journal, samples before, sway outputs, processes) and a line in `crashes.csv`. Running and **enabled at
      boot** (operator approved 2026-11-17). **Size cap 100 MB** for its whole state dir (operator): oldest crash bundles
      deleted first (crashes.csv line kept, marked pruned), then the oldest half of the samples; journal files in a
      bundle capped at 5 MB each. Samples alone are ~2 MB (7 days at 30 s).
- [x] **FreeShow network servers (2026-11-17, operator):** **StageShow (5511) and ControlShow (5512) disabled**
      (`settings.json` `disabledServers.stage/controller=true`; backup `settings.json.bak-20261117-before-servers-off`).
      ControlShow could operate FreeShow with no password; StageShow is a view-only stage page the booth doesn't use
      (the stage TV is FreeShow's own Stage output on DP-3). **RemoteShow (5510) kept** (operator uses it to drive
      slides), 4-digit PIN. Verified after restart: only 5510 listening, its page answers; windows back in place.
- [ ] **Subsplash push notifications for volunteer alerts (future):** needs API access via the Client Success Manager +
      developer docs (https://developer.subsplash.com/form/). Plan, Subsplash's answers and open questions:
      `docs/planning/subsplash-notifications-api.md`. Interim free channel: Telegram group — **live 2026-11-22** (see below).
- [ ] **Documentation + tutorial programme (2026-11-18, draft):** `docs/planning/documentation-plan.md` — module list
      (Operate/Understand/Fix/Maintain/Change/Reference), video kinds and lengths, agent's part, booth-visit worklist,
      phases, and questions for the operator (round 1 answered 2026-11-18: two-person crew, MIX deep dive, local-first site,
      cloned voice + voice workstream, EVENTS track; round 2 answered: event mix/notice/policy, Sunday-baseline
      scene priority, event request form; round 3 pending). **Dashboard AI chat panel retired 2026-11-18**
      (operator; code removed, dashboard restarted, chat window closed, sway reloaded; deployed by hand, not the
      installer, to avoid shipping the Telegram session's uncommitted booth-notify.sh). End-of-service wording fixed everywhere to **Stop Livestream** (operator's routine; camera-off is the backstop) — the intro video's narration line still says "switch the camera off": fix when the video is re-voiced. New drafts: `portal/content/glossary.md`, `sunday-checklist.md`. Voice A/B:
      `docs/video/voice-calibration-script.md` + `voice-compare.py`, renders in `~/Videos/voice-compare/`.
- [x] **Camera-loss protection BUILT + INSTALLED 2026-11-29 11:10–11:20** (decision 11-18; draft patch applied + finished):
      2 h protected window, "Camera lost - stream still live" (urgent) / "Camera back" alerts, red widget banner
      (`/api/camera-watch`), Stop confirmation reworded. Tests: camera-watch 16 cases (protected window, expiry, reconnect gap
      with a negative control, hung probe with a negative control), alerts suite, banner rendered headless. Found + fixed on the
      way: (1) **camera watcher had been hung since 11-24 03:59** (RTSP probe ignored SIGTERM with the encoder off: no camera
      watching on 11-25 or 11-29) -> ffmpeg `-timeout` + `timeout -k 2`, new health check "camera watcher reporting";
      (2) **false "Stream ended" on 11-25 18:59**: a capture auto-restart bounces the relay; now no ended/live alerts for a
      bounce (a real end still reported); (3) widget: a failed initial load stopped the safety banners from ever starting ->
      banners start first; (4) alert watcher's resend loop never exited (tests took minutes) -> exits with the watcher.
      **Operators: end of service = press Stop Livestream** (switching the camera off no longer ends it within 2 h).
      **11-25 explained (operator, 2026-11-29):** the Subsplash event was scheduled for 1 hour and Subsplash ended it at
      ~19:01 mid-service; the operator pressed Stop at 19:04 (clean SIGTERM, no SRT error). The 18:59 relay bounce was ours
      (capture auto-restart). Volunteer pages updated: schedule special services/events with 30–60 min to spare;
      camera loss no longer ends the stream (quick-reference, fix-livestream, events, field-guide.html).
      **Field Guide artifact not republished** with these edits (republish `portal/field-guide.html` to the guide URL).
- [x] **RESOLVED 2026-11-29 (see above) — RISK: camera-loss auto-stop can end a Sunday event for good (found 2026-11-18, nothing
      changed):** `livestream-camera-watch` stops the relay after 60 s without an RTSP frame from the PTZ camera's
      *network* side (not the SDI feed the ATEM uses). Operator 2026-11-18: Subsplash ends an event ~90 s after the
      stream stops and an ended event can't be restarted. So a camera network/encoder glitch mid-service = stream over
      for the day. Options: (a) keep; (b) inside the service window (e.g. until 10:50 Sun) require the camera gone
      for much longer (5–10 min) or don't auto-stop at all; (c) stop only when the camera is gone *and* the ATEM
      program picture is black/static. Also: reword the widget's Stop confirmation ("ends today's Subsplash event;
      it can't be restarted"). Not live-changed.
      **Operator decision 2026-11-18: option (b) + alert.** For the first **2 h** of a live session, camera loss
      must NOT stop the stream (audio + slides/placard beats ending the event); instead a **camera-lost alert**
      (phone + livestream-widget banner; "camera back" too). After 2 h, camera loss still ends it as a backstop
      (operators normally press Stop Livestream). Session = relay first seen active; reconnect gaps (< 5 min)
      don't restart the window. Plus the Stop-confirmation rewording. **To build in a feature session** (the
      tutorial session is docs only). Untested draft of the watcher part (state file + log lines; no tests,
      alert pattern or widget banner): `~/.local/share/soundbooth/drafts/camera-watch-protected-window.patch`.
- [ ] **Idea: PC-only audio(+still image) fallback stream (operator 2026-11-18, "worth developing at some point"):**
      if the ATEM or its capture dies, stream a still placard image + the board's stereo USB feed (33/34) straight
      from the PC to Subsplash, bypassing the ATEM. Watch A/V sync. Separately (docs, no code): a ready-made
      FreeShow **placard** slide ("camera problem, audio continues") for the ATEM's Camera 3 when only the camera dies.
- [ ] **Idea (operator, 2026-11-18): image the booth PC to the church NAS** while waiting for the spare SSD (interim disk-image backup; continuity plan's disk image). Not started.
- [ ] **Cancel Restream (operator, 2026-11-18):** unused paid subscription; the operator keeps forgetting. Listed in `docs/duties.md`.
- [ ] **Event audio recording control (operator, 2026-11-18; feature, not started):** a way to start/stop a local
      recording of the board's USB 33/34 stereo capture on its own (dashboard/widget control), for events without
      a stream and for photographers who want the board's audio. Today `stream-audio-follow` records it only while
      the stream is live.
- [ ] Overflow-TV glass-to-glass latency measurement (phone filming a clock on camera + TV).

## 2026-12-20 — Network usage limits (IT objected to 2 s pinging)

- **Operator: set limits on network usage that reflect responsible behaviour.** Policy table in SYSTEM-STATE
  "Network usage limits", enforced in code (overrides can only make scripts quieter). INSTALLED 13:20 (stream off;
  `wan-watch` + `livestream-camera-watch` restarted; health / autostart run fresh):
  - `wan-watch` diagnostics: one check per 10 s (was 2 s), one ping per round unless it fails, hard cap 15 min
    (was 30), 4 runs a day, one 3-cycle trace per run at most every 30 min. Test now 31 checks.
  - Camera watcher: probes only while the stream is live (not in the 30 min before), every 30 s (was 15).
  - Autostart camera wait: every 30 s (was 15). Health ATEM/camera pings: result reused for 60 s.
  - Verified: watchers idle with the new limits logged; window test 27 checks; quick suite + drift check pass.

## 2026-12-20 — Network checks only before / during a livestream

- **Operator: limit any network checks to before / during a livestream.** New sourced helper
  `livestream-window.sh` (relay up or restarting, scheduled-start job running, or next weekly/one-time start
  within 30 min). INSTALLED 13:04 (stream off; `livestream-camera-watch` restarted; health and preflight run fresh).
  - `livestream-camera-watch`: no ping / RTSP frame outside the window (was every 15 s, around the clock).
  - `soundbooth-health.sh` `atem-net` / `camera-net`: PASS "not checked" outside the window (was ~every 10 s
    while the dashboard is open, i.e. always).
  - `booth-preflight`: now also sees one-time starts (**Christmas Eve 16:56 would have had no Ready alert**).
  - Verified live: watcher idle + state fresh, health "not checked", 0 probe processes in a 30 s sample.
    Test `livestream-window-test.sh` (23 checks); camera-watch, health-unit, booth-alerts suites still pass.
- [ ] **12-24 ~16:26 on:** the window opens; camera/ATEM checks and the 16:41 Ready alert should appear.

## 2026-12-20 — Internet drops: IT sees none; network watcher now runs only when the stream fails

- **IT could not confirm any drops.** Booth evidence: 23 internet drops 12-13..12-20 (4-17 s, in clusters, a third at
  3-6 AM), router 192.168.2.1 answering through all of them; on 12-20 the SRT relay failed 09:41:10 between two drops,
  so real traffic failed. Path: router → Comcast 96.120.26.221. The ~29 s "router DOWN" entries were boots, not outages.
  **Report for IT:** `docs/network/2026-12-20-internet-drops.md` (asks for the modem event log, router WAN log, Comcast).
- **Operator: no routine pinging; 2 s checks only as diagnostics when the stream fails.** `wan-watch.sh` rewritten and
  INSTALLED (service restarted 12:49, stream off): idle journal follower; on relay failure it runs ~5 min of
  diagnostics (mtr path trace; router, next hop beyond it, 1.1.1.1/8.8.8.8, TCP 1.1.1.1:443 every 2 s) and logs where
  it broke. Same log wording, so booth-alert-watch needs no change. `wan-watch.sh --diagnose [MIN]` by hand. Test
  `audio-routing/tests/wan-watch-test.sh` (19 checks, stubs only). Live check: 6 s manual run traced the path and
  cached the next hop. Trade-off: no more record of drops while nothing is streaming, and a drop that ends before the
  stream notices (5-15 s) can be missed.
- [ ] **IT:** send them the report; ask for the modem event log at those times.

## 2026-12-20 — Outside code review (DeepSeek) checked against the booth

Review findings verified on the booth and acted on (repo only; nothing live changed):
- **Test hermeticity:** `health-check-unit-tests.sh` failed 7 sway checks when run from a GNOME shell (inherited
  `XDG_CURRENT_DESKTOP`); the sway block now pins `XDG_CURRENT_DESKTOP=sway`. 52/52 with it unset, sway or GNOME.
- **New test `audio-routing/tests/livestream-once-test.sh`** (in `run-all.sh`): hermetic `--once` / `--once-clear`
  lifecycle with a stub systemctl (47 checks); the real timer is never touched. Christmas Eve timer survived the
  09:22 reboot today (still Thu 2026-12-24 16:56).
- **Docs drift fixed:** `AGENTS.md` audio summary (ch 21 line-out is the default, USB return secondary; program
  path vs SRT livestream separated; "house silent" steps), root `README.md`, `portal/README.md` (no TiddlyWiki),
  `dashboard/README.md` (deployed as a service; preview tiles are services; sway places the widgets),
  SYSTEM-STATE ufw line (it said "active"; it is off) and Mixer bullet; `docs/INDEX.md` gains `portal/README.md`.
- **Still open (not done here):** the security fixes (`audit-fixes-2026-12-16.sh --check` on 12-20: ssh passwords,
  firewall off, spotify sources, companion links, libvirt, logrotate dup — all TODO; needs the operator with sudo,
  not during a service); trimming this Open items list; `run-all.sh` SKIP-vs-FAIL for missing local tools;
  Field Guide republish (already listed).

## 2026-12-17 — One-time livestream start survives shutdown

- **Bug:** the widget's one-time start (special event) was a `systemd-run` transient timer in /run, so any shutdown
  or restart between setting it and the event deleted it silently. The Sunday checklist shuts the PC down, so the
  Christmas Eve start (set today for Thu 2026-12-24 16:56) would have been lost after Sunday 12-20.
- **Fix (installed + tested):** `livestream-schedule.sh --once "YYYY-MM-DD HH:MM"` / `--once-clear` writes/removes a
  real, enabled `~/.config/systemd/user/livestream-once.timer` (`Persistent=false`) → new repo unit
  `livestream-once.service` → starts `livestream-autostart.service` (camera wait), then deletes the timer. Dashboard
  `set_once`/`cancel_once` call the script. Lingering is on, so it fires even with nobody logged in.
  Tested with dummy units: fires on the second and removes itself (also from inside a unit); a past date never fires.
  The real fire path was not triggered (it would start the actual autostart job).
- **Christmas Eve start migrated:** the old transient timer was replaced by the saved one, Thu 2026-12-24 16:56:00 CST.
- [ ] **Check on 12-24:** the widget countdown shows "One-time · Thu, Dec 24, 4:56 PM" before the service; after it fires,
  `ls ~/.config/systemd/user/livestream-once.timer` should be gone (self-cleanup on the real unit).

## 2026-11-22 (afternoon/evening) — ch 21 verified, board mapped, architecture design
- **Ch 21 at the board (operator):** a spoken Piper clip played to Mixer is clear on ch 21 with the original stereo cable back in (the loopback puts the
  mono sum on the LEFT wire; ch 21 is balanced). Operator's 1/8-to-1/4 adapters tested: the TS adapter passes the left channel only (ring not
  connected), so a spare mono guitar DI behind it would work only while the loopback runs; the permanent fix is still a stereo DI with a MERGE switch (to buy).
  Operator trimmed ch 21 by -4 dB: USB-capture peak -5.7 -> -10.0 dBFS.
- **Board USB capture:** healthy (raw ALSA `hw:3,0`, 64 ch, 5 s and 9 s runs, no `-71`); board on its own bus (3), ATEM on 5.
- **PipeWire/WirePlumber packages held (operator ran `apt-mark hold`, 16 packages).** Unhold deliberately: `sudo apt-mark unhold <names>`, upgrade,
  check the next morning's `lineout` self-test.
- **Field Guide artifact republished (v7)** with FlexMix 1-2, Stop Livestream and the chat panel retired.
- **Board mapped by the operator's read-out:** `docs/mixer-channel-map.yaml` is the source (channels, mixes, DCAs, back-panel cables, AVB sends,
  input patch, ear mixes, stage-box walk-through); `docs/mixer-channel-map.md` is generated by `docs/tools/gen-mixer-channel-map.py`
  (`--check`). Findings: Mix 11/12 is the SUBWOOFER aux (the old docs called it the bass player's monitor: fixed); ch 25/26 = USB sub/house
  (renamed USBsub/USBhse); PC audio therefore has two board paths (analog ch 21 regular, USB 25/26 spare); both stage boxes output sends 1-8
  (the board's Remote I/O screens), sends 9-16 feed ear mixes; choir mics are in no ear mix; Jordan's and the drummer's ear mixes carry the four
  drum channels individually and no audience mics. FAT-channel values deliberately not recorded (they change weekly).
- **`docs/signal-chain.yaml` reconciled:** TD-27 -> DI800 -> stage-right box (was drawn into stage left), back-panel outputs (Mix 1+2 -> ATEM mic in as two XLR
  to one 1/8 in TRS; Mix 3 one XLR split to the Crown; Mix 11+12 two XLR to the Peavey), ch 21 "regular", board EarMix names.
- Commits (all on `main`): `bb45fe1`, `a2ad34b`, `233df7c`, `5caaf1c` and this STATUS update.

## 2026-11-18 — Stream mix confirmed: FlexMixes 1 & 2 -> ATEM
- Operator: the board sends a **stereo stream mix to the ATEM via the 32SX's FlexMixes 1 & 2**. Guide
  (`portal/field-guide.html`: wire now solid, labelled "FlexMix 1–2 (stereo)", note + sound-paths card) and the
  video (`scenes.html` wire + label, narration line in "The livestream") updated; video rebuilt `--engine clone`
  (previous copy `~/Videos/soundbooth-intro.prev.mp4`). Recorded in `docs/equipment-and-connections.md` and
  SYSTEM-STATE. **Republished 2026-11-22 (v7, repo copy incl. FlexMix 1-2, Stop Livestream, chat retired)**: publish
  `portal/field-guide.html` to the guide URL and upload the new MP4, or fold into the video-link change.

## 2026-11-18 — Newcomer intro video (synthetic narration)
- `~/Videos/soundbooth-intro.mp4` (4.5 min, 1080p, 9 MB; not in git). Embedded at the top of the Field Guide
  artifact (asset store; guide now declares the `assets` capability). Built by `docs/video/build-video.py`:
  48 narration lines (each = one visual step in `scenes.html`), Piper TTS (`~/.local/share/soundbooth/tts-venv`,
  voice `en_US-lessac-high` in `~/.local/share/soundbooth/tts-voices/`), `render.js` renders transition frames,
  ffmpeg holds + muxes (loudnorm, peak -1.2 dB). Rebuild after editing lines: ~1.5 min (voice cached in
  `~/.cache/soundbooth-video/tts`). Never build during a service.
- Unconfirmed claim in the narration (same as the guide's dashed line): "the board sends a separate stream mix
  to the ATEM". Confirm the cable, then fix the line if wrong.
- **Narration now in the operator's own voice** (operator approved the samples): Chatterbox voice clone (MIT, CPU,
  `~/.local/share/soundbooth/clone-venv`, Python 3.11 via uv; needed `setuptools<81` for the Perth watermarker,
  which stays on). Reference: 18.6 s of the operator's own recording, in `~/.local/share/soundbooth/voice-ref/`
  (mode 700, not in git). `build-video.py --engine clone` -> 5.0 min video; 48 lines in ~25 min of CPU, cached.
  Stock-voice version kept as `~/Videos/soundbooth-intro-stock.mp4`. Guide's player now plays the cloned version
  (old asset deleted) and says it is AI-generated from the steward's recordings.
- Voice test page (private): https://claude.ai/artifact/RemU5LwRsEFeXEt87veiET

## 2026-11-18 — Soundbooth Field Guide (illustrated) + portal refresh
- **Field Guide** published as a private Claude artifact (operator's account; share from its Share menu):
  https://claude.ai/artifact/QBqCgCXdSXsFWmjT56ZKXf . Source kept in the repo as `portal/field-guide.html`
  (the artifact's publish source: no <!doctype>, the publisher wraps it; opens fine from file:// too).
  Sections: signal flow, a normal Sunday, four screens, booth screen, sound paths, phone alerts, fixes, helpers,
  glossary. No addresses/keys/names. **To confirm:** the cable carrying the board's stream mix into the ATEM
  (drawn dashed) — not documented anywhere. Keep the guide in step with SYSTEM-STATE when the booth changes.
- `portal/index.html` rewritten: points to the guide; stale GNOME keys, USB-as-FOH, VLC and qpwgraph removed.
- Dashboard Services label "Sanctuary TV Display" -> **"Overflow TV Display"** (+ the stop-confirm text);
  dashboard restarted to reload its cached list; verified through the API.

## 2026-11-17 — Phone alerts (ntfy) built and live
- Operator's choice from the "one thing with significant benefit" discussion (runner-up to a standby boot SSD,
  which is still recommended: spare 1 TB SSD + weekly bootable copy). Public ntfy.sh, random topic in
  `~/.config/soundbooth/notify.conf` (not in git); operator has the app.
- New: `booth-notify.sh` (send, dedupe, auto priority, spool + resend when offline), `booth-alert-watch.service`
  (journal -> alerts; no existing service changed), `booth-preflight.timer/.service` (ready/not ready 15 min
  before each scheduled start; "not live yet" 12 min after). Installed, enabled, running 12:51.
- Tested: `booth-alerts-test.sh` 18 checks (dry run); real sends 12:51: "Booth alerts: test" and a live
  readiness check ("NOT ready": board + ATEM off) — both accepted by ntfy (HTTP 200). **Operator to confirm they
  arrived.** First real use: Sunday 11-22 (readiness ~09:08, live, ended).
- Slip: the first test used `cmd | grep -q` under pipefail (the known race); fixed to capture-then-match.
- **iPhone: ntfy messages arrived in the app but never as banners** (resubscribed; Focus allowed; banners on;
  all 4 messages confirmed on the ntfy.sh server). **Switched primary delivery to Pushover** (operator already had
  it): app "Soundbooth", keys in notify.conf; validate OK (device "iphone"); **banner confirmed by the operator**.
  booth-notify sends to every configured service; an alert counts as sent if either accepts it.
  Slip: the first Pushover test went out through the old ~/bin copy (repo edited, not installed) — always run the
  installer after editing a script.

## 2026-11-17 (afternoon) — Simplifications: USB recovery layer out, widgets tiled
- **Overflow TVs stay on the PC (operator):** ATEM HDMI 2 carries Camera 3 (FreeShow) to the FOH TVs most of the
  time and is switched to the camera only occasionally; the overflow TVs need program. Different content, so no
  splitter; the ffplay/DP-4 path stays. No hardware encoder either.
- **USB audio escalation/recovery removed (operator):** deleted `presonus-usb-watch` (+unit, no-reset drop-in),
  `presonus-recover.sh`, `presonus-usb-reset` + `install-usb-reset-helper.sh` + `sudoers.d/presonus-usb-reset`,
  `presonus-loopback-check.py`, `tests/usb-reset-checklist.md`. Watcher stopped/disabled, installed copies removed.
  The watcher's one useful job (restart the bridge when the board powers on) moved into the bridge unit:
  `StartLimitIntervalSec=0`, `RestartSteps=6`, `RestartMaxDelaySec=60` (measured retries 10/14/20/28/42/62/62 s with
  the board off). Channel 21 (analog) is the regular path; USB return secondary. SYSTEM-STATE audio policy corrected.
  **Operator, with sudo:** `sudo replicability/provision/root-setup.sh` now REMOVES `/usr/local/sbin/presonus-usb-reset`
  and `/etc/sudoers.d/presonus-usb-reset` (copies to /root); `--check` flags them until then.
- **Widgets tiled, not floating (operator never wanted floating):** booth = FreeShow 1640 | Spotify 860 |
  [Camera 470x760 / Ops] | Livestream 470, built as nested pairs (Sway's `resize set` spreads over all siblings; a
  flat row never converged). `assign` to booth + `for_window ... exec sway-booth-layout.sh --widgets` re-places the
  column after a widget restart; layout runs serialized with flock. Removed: `gaps right 940`, `sway-booth-guard.py`,
  `sway-fix-widgets.sh`, the waybar fix-widgets drop-in; widget launchers skip `settle` under Sway (GNOME unchanged);
  Files overlay geometry 2500,36 940x1404. `sway-config-test.sh` now checks exact geometry, restart re-placement,
  floating->tiled conversion and unplug. **Applied live 12:13** (reload + layout); looks as before (widgets 10 px
  wider, 12 px gap gone, Ops 24 px taller). Widgets now only on the booth workspace (dash/panels use full width).
  Slips while doing it: the first live run missed the still-floating widgets (fixed + tested); a test `pkill -f`
  killed the caller shell (test now kills by PID; orphaned headless test sway cleaned up).
- **Off-screen "Subsplash Dashboard" window = the booth web browser** (Vivaldi, the Super+5 Web overlay) stranded at
  x=390178 (cause unknown; it was already there before the reload). Re-parked with `sway-slot.sh web --park`
  (operator chose this over closing): browser and tabs untouched; Super+5 shows it at 0,36 1640x1404 (verified).

## 2026-11-17 — Complexity analysis; PTZOptics CMP removed
- **CMP removed (operator):** launcher, watcher, both units, the health check `camera-mgmt` + its unit tests,
  the installer's must-not-enable entries, the dashboard "Camera Preview" group + "Restart Camera Preview" quick
  action, and the app on disk (`~/AppImage/Camera-Management-Platform-1.9.7*`, ~375 MB) + `~/.cmp_config`.
  Config kept as `~/.local/share/soundbooth/cmp-config-20261117.tar.gz` (24 KB; may hold preset names). Camera
  control = the camera widget (`ptz.py`); presets live on the camera. Dashboard restarted to drop the cached list.
- **Complexity analysis (scripts ~10.1k lines, 38 units):** about half is accidental, from design choices rather
  than needs. By area: PC as video path (ATEM USB capture, ffplay on DP-4, SRT encode) ~2.6k; app audio over the
  PreSonus USB link ~1.9k; floating widget windows + placement ~1.4k; GNOME fallback ~0.9k; livestream automation
  ~0.9k; health/installer ~1.6k. Commits and STATUS mentions concentrate in capture, Sway/widgets and PreSonus.
  Agent-hard parts are not the code volume but physical-layer faults, interactions between guards, and faults that
  only reproduce live.
- **Operator answers (2026-11-17), shaping what is worth doing:**
  - ATEM outputs: USB 1/2 = recording SSD + PC; HDMI 1 = multiview monitor; HDMI 2 = probably the **FOH TVs**
    (camera/program on them). **To verify at the booth** — the equipment doc says DP-2 drives the FOH extender
    directly. If the FOH TVs show ATEM program, a 1x2 HDMI splitter on that output could also feed the overflow
    extender and retire the ffplay/DP-4 path.
  - **Channel 21 (analog line-out) is used regularly** for app audio; the USB return is "nice to have", kept
    working for occasional use. SYSTEM-STATE still calls USB the default FOH path: correct it after confirming.
    Note: the stream mix **is** recorded over USB every service (`stream-audio-follow`, ~700 MB/week since 10-25).
  - Floating widgets were chosen for modular columns; a single tiled page is fine if it looks the same.
  - No hardware encoder for now (ATEM SRT unreliable; one PC keeps flexibility and automation).
- **Candidate simplifications left:** splitter for the overflow TVs (after verifying HDMI 2); demote the PreSonus
  USB bridge's self-healing layer if ch 21 is primary; widgets as tiled containers or one page; GNOME after a disk image.

## 2026-11-17 — System review: two bugs fixed (follower socket leak, health check noise when idle)
- **`atem-record-follow` socket/thread leak (fixed, installed, follower restarted 08:4x):** pyatem has no close(); each
  `AtemProtocol` opens a UDP socket + a socketpair + an "atem-udp" thread that never ends. `connect()` dropped failed
  attempts without releasing them, and the follow loop abandoned the old session on every reconnect (incl. the
  deliberate idle refresh, so it leaked with the ATEM on too). With the ATEM off it hit 1024 fds and died with
  "Too many open files" every ~1 h 54 min (10-13x/day since 2026-11-08). New `close_atem()` stops the thread via
  pyatem's own OSError exit path and closes all three sockets. Test: 4 failed connects left 12 sockets + 4 threads
  before, 0 + 0 after; live follower steady at 2-5 sockets over 3 min (was +9/min).
- **Health check idle mode (fixed, installed):** board + ATEM both off and no stream live -> one INFO line
  ("Booth hardware off ... N results hidden") instead of ~9 FAIL / ~7 WARN; exit 0. One device missing or a live
  stream still reports in full. Also hides capture "inactive" (it restart-loops without /dev/video0).
  `SOUNDBOOTH_HEALTH_IDLE_MODE=0` restores the old output. JSON gains `idle`, `idle_skipped`; the Health widget
  shows "Booth Hardware Off" + the INFO line. 12 new unit checks (health-check-unit: 52/52); all 13 suites pass.
- **Review findings still open** (see Open items): FreeShow idle CPU, FreeShow remote ports.

## 2026-11-15 — Viewer reported "double audio" that cleared up by itself
- **Our side, from the journal:** the SRT link to Subsplash broke **twice**: 10:35:20 and 10:36:51
  (`Error submitting a packet to the muxer: Input/output error` → relay exit 251). systemd restarted
  the relay after 8 s each time; the stream ran on from 10:37:07. The capture never stopped (no audio
  wedge, `ffmpeg-capture-watch` silent), so nothing in our encode can double the audio: it is one ATEM
  input, no mixing.
- **Most likely:** Subsplash's player re-joining the reconnected stream replayed or overlapped a few
  seconds of audio, which would sound doubled and then clear up. Not confirmed: ask the viewer for the time,
  and listen to the Subsplash recording around 10:35-10:37.
- Also seen: stream-leg UDP "Packet corrupt" 10:08-10:16 (video only, dropped by the relay) and 7 corrupt
  ATEM MJPEG frames during the service; load average 14-17 that morning.
- **Root cause (2026-11-15 analysis): a short internet-side outage, not the PC and not Subsplash.** In the same
  minute Tailscale's TCP connections to two unrelated hosts (control 192.200.0.106, DERP 199.38.182.118) were
  reset by peer (10:35:35, 10:35:59, 10:36:07). The LAN stayed up: the camera (other subnet, through the router)
  never went unreachable, so the router was routing; the WAN/NAT side or the ISP dropped. CPU, encoder speed,
  frame drops and upload (~7 Mbps of a 25 Mbps line) were all normal. The relay has no other I/O failures in the
  logs since October; earlier Tailscale resets were all overnight (02:00-04:00: ISP/router maintenance).
- **Why it became an audible fault:** libsrt declares the link dead after 5 s without the peer (its default
  peer-idle timeout), the relay exits, systemd waits 8 s, and the relay reconnects. Subsplash's player re-joining
  the new connection is what viewers heard as doubled audio.
- **Internet outage confirmed by church IT (operator, 2026-11-15).** Remediation (2)-(4) superseded by the
  2026-11-15 ~16:55 reconnect speed-up + wan-watch (open items). Original proposal: (1) church IT: router/ISP logs for 10:35-10:37 to name the WAN event;
  (2) let SRT ride through short outages instead of reconnecting: test after a service whether ffmpeg's SRT
  `timeout` raises the peer-idle timeout, with a local listener paused for 8 s; (3) RestartSec 8 -> 2 s for
  faster recovery when it does break; (4) log a WAN probe (gateway + public host every 2 s) while live,
  so the next drop is timed and placed.

## 2026-11-15 — Camera widget lands in the middle of DP-1 after boot (fixed; installed 2026-11-15 10:54; verified after the 11:09 reboot: settled at 2512,36 in 10 s)
- **Cause (reproduced on a headless test sway with real Vivaldi):** under Sway an X11 move (`xdotool windowmove`, and
  Chromium's own `--window-position`) is a configure request; Sway answers it for a floating window by **re-centring it
  in the workspace** (2512,28 -> 1020,358). `widget-window-ctl.sh settle` kept doing that, and `--sync` then **hung**
  waiting for a move Sway never makes (camera's settle ran 08:10 -> 08:21 on 2026-11-15). The guard and
  `sway-booth-layout.sh` fixed it at 08:10, then the late settle re-centred it with nothing left to fix it.
- **Fix:** `widget-window-ctl.sh move` uses `swaymsg ... move absolute position` under Sway (xdotool kept for GNOME).
  Also unified the Sway y to **36** (below waybar): `sway-booth-guard.py` and the camera/livestream launchers still used 28.
  Tested: patched settle -> 2512,36 in ~9 s, no hang. `tests/run-all.sh` 13/13 pass.
- **To install (after service):** copy `audio-routing/scripts/{widget-window-ctl.sh,sway-booth-guard.py,start-widget-camera.sh,start-widget-livestream.sh}`
  to `~/bin`, restart the guard (`pkill -f sway-booth-guard.py; swaymsg exec ~/bin/sway-booth-guard.py`); verify at next reboot.

## 2026-11-08 (afternoon) — System analysis follow-through (see docs/system-analysis-2026-11-08.md)
- **Done + installed:**
  - Preview tiles: `-skip_loop_filter all`, UDP fifo 100000 → RSS **2.2 GB → 0.4 GB**, CPU 66% → 56%.
    Keyframes-only is now the **default** (operator: 2 s refresh is fine) → **~3% CPU, ~140 MB per tile** (was ~35%/~1.1 GB).
  - `hdmi-preview-grim`: full-size PPM + ImageMagick `-scale`, every 2 s (grim's `-s` scaler was the cost; its JPEG is
    disabled in this build) → ~0.09 vs 0.30 CPU-s per grab, ~6-7x less overall.
  - **pipefail + `cmd | grep -q` race** (SIGPIPE → false "not found", 293/2000 measured): 12 scripts now use `pipe_has`.
    Health check was flaky (~1 in 4 runs warn/fail) → 10/10 clean (52/0/0). Also ensure-audio-routes PreSonus port detection.
  - Health: sway-aware display check replaces the GNOME XAUTHORITY false WARN.
  - watch-lib: junk lines no longer count as restarts; capture watchdog catches an ffmpeg that never writes progress.
  - New tests: livestream-camera-watch (8), ffmpeg-capture-watch (13), boot-gate (9), watch-lib (6); **`bash tests/run-all.sh`**
    (`--quick`, `--live`) — all pass. Run it before any `~/bin` install.
  - User units: masked spice-vdagent, ubuntu-insights timers, ubuntu-report. Dashboard manifest DP-2/DP-3 preview →
    `hdmi-preview-grim.service`. (gnome-remote-desktop / hdmi-preview / display-layout-guard were briefly disabled, then
    **restored** in the GNOME-leftovers pass — they are the GNOME fallback's units, gated to GNOME.)
  - Repo: removed VLC launchers, keyring one-off, booth-multiview; `~/bin` copies renamed `*.retired-20261108`.
    STATUS pre-October → `docs/status-archive-2026.md`.
- **System cleanup APPLIED by operator (verified 2026-11-08):** snap refresh Mon–Fri 02:00–04:00 (next: Mon 02:00); package
  upgrades Mon–Sat 03:00 only; Open WebUI + docker removed (8080 closed); Companion removed (8000 closed); libvirt/Samba/CUPS/
  ModemManager disabled (139/445/631 closed); dragon/snap-store/kf6/lxqt snaps + old revisions removed; journald capped 300M;
  rc configs purged. **Root fs 85% → 65% (16 GB free).** AV services all still active, no failed units.
- **Measured FOH software-audio latency ≈ 73 ms** before the console (PW graph 21 + parec 21 + aplay/USB 31). FreeShow video
  audio lags picture noticeably (> ~45 ms). Rehearsal experiment (not live): PipeWire min-quantum 512 + `PRES_FOH_LATENCY_MS=10`
  (est. ~37 ms) — watch bridge underruns + PreSonus USB health; revert if any dropout.
- **GNOME leftovers pass (done):** operator chose to **keep GNOME as a working fallback**. Restored display-layout-guard (+test,
  unit) and the GNOME preview mapping I had removed; installer enables the GNOME-gated units again; all GNOME-only files labelled
  `GNOME FALLBACK ONLY`; SYSTEM-STATE "GNOME fallback session" documents the set. Removed `capture-screen.py` (grim/Playwright
  replace it). `vlc-display-lib.sh` → `display-env-lib.sh` (compat symlink in `~/bin`). Health `session-apps` rewritten for sway
  (sway config launches each app + key windows on the right outputs; GNOME branch for the fallback) — 13 new unit checks; the health
  unit tests now test the repo copy first, not `~/bin`. Live health 59/0/0 with gear on.
- **Still open:** back-TV glass-to-glass measurement (phone filming a clock on camera + TV).

## 2026-11-08 (after service) — Boot-settle gate + watchdog + banner INSTALLED
- Installed to `~/bin` (backups `*.bak-20261108`): `soundbooth-health.sh`, `ffmpeg-capture-watch.sh` (restarted), `start-ffmpeg-capture.sh`
  (new boot-settle gate; takes effect at next boot — later restarts skip it). Dashboard backend restarted; livestream widget relaunched.
- Hypothesis check across 17 boots: only today's start exceeded ~16 s of startup dup frames (495 = 16.5 s; next worst 12.9 s → 6 xruns),
  and only it wedged — consistent with the ~16 s audio thread_queue tipping point. Capture started 14 s after boot, same 3 s as sway/FreeShow.
- Verified: gate end-to-end (settled: passes in 10 s; 12 cores loaded: holds to cap then starts), watchdog shows "Capture starting" during the
  gate (no false stall), widget banner red/amber/hidden on the real DP-1 widget (grim), `/api/capture-health` live.
- Decided (see chat): **not** shrinking `thread_queue_size` (doesn't fix the mechanism; 8192 was a July fix). **Wallclock timestamps
  (`-use_wallclock_as_timestamps 1`)**: only after a reproduction + lip-sync A/B on a non-service day.
- **Reboot test 10:51 (camera on): PASS.** Gate held 55 s: CPU idle was fine (55-73%) by uptime 40 s, but the **ATEM delivered 0/90 video
  frames until ~uptime 60 s** — so the old script started ffmpeg ~40 s before any video existed, which is the likely real trigger of the
  startup dups (not only CPU). Passed 2/2 at uptime 66 s. Result: dup_frames=2 (vs 495 this morning), 0 ALSA xruns, PCM RUNNING and drained,
  watchdog "Capture healthy" (cpu ~509%). Boot-to-feed now ~70 s.
- **Next boot — verify the gate (operator rebooting with camera on, 2026-11-08):**
  ```bash
  journalctl --user -u ffmpeg-capture -b --no-pager -a -o short-precise | tr '\r' '\n' | grep -a -E "gate|Started ffmpeg"   # how long it held, why
  journalctl --user -u ffmpeg-capture -b --no-pager -a -o cat | tr '\r' '\n' | grep -a -oE "speed= *[0-9.]+x|dup=[0-9]+" | head -14   # startup speed/dups (want dup << 480)
  journalctl --user -u ffmpeg-capture -b --no-pager -a | tr '\r' '\n' | grep -aci "ALSA buffer xrun"   # want single digits
  cat ~/.local/state/soundbooth/capture-watch.json; journalctl --user -u ffmpeg-capture-watch -b --no-pager -o cat | tail -5
  ```
  Pass = gate logged pass/timeout, startup dups well under ~480, xruns single digits, watchdog ok, widget banner hidden.
- UI checks: Playwright 1.65.0 in `~/node_modules` (`NODE_PATH=$HOME/node_modules`), headless Chromium works.

## 2026-11-08 — Live: clicking on livestream + back TV = ffmpeg-capture ATEM audio wedge (FIXED live by restart; fixes installed after service — see above)
- **Symptom:** clicking on Subsplash stream AND back TV (DP-4) — both fan out of `ffmpeg-capture`, so the fault is at/before capture.
- **Cause:** ffmpeg stopped draining `plughw:Extreme,0`. `/proc/asound/Extreme/pcm0c/sub0/status` showed appl_ptr frozen while hw_ptr ran,
  the 2 s buffer (96000 frames) hit XRUN, sat ~2.5 s, recovered, repeat (~5 s cycle). **1366** "ALSA buffer xrun" lines 07:51-09:46 vs 13 on
  11-01. Wedged from capture start; machine had **fresh-booted at 07:51:38** (so not a stale week-long session). CPU/load matched 11-01
  (capture ~473%, load1 ~19-21), USB topology fine (32SX bus 3, ATEM bus 5), USB drives idle. Root cause of the input-thread block still unknown
  (suspect ffmpeg internal queue / mux interleave backpressure).
- **Fix (operator-approved, live):** `systemctl --user restart ffmpeg-capture` at 09:46:19; display + relay back 09:46:24; Subsplash event
  survived; operator confirmed audio good in room and online. 0 xruns afterward, appl_ptr tracks hw_ptr ~0.25 s behind.
- **Why nothing alarmed:** `soundbooth-health.sh` program-audio grepped `journalctl` without `-a`; ffmpeg's xrun warning shares a line with its
  `\r` progress output so journald stores it as `[blob data]` → counted **1** instead of 1366 → PASS. `ffmpeg-capture-watch` only checks CPU
  (stayed high).
- **Done (repo, committed):** health check now uses `journalctl -a` + `grep -a`, adds a last-5-min rate (≥3 → FAIL "xrunning NOW"), and a live
  PCM probe (XRUN state, or hw advancing with 0 frames read in 1 s → FAIL). Replayed against this morning: FAIL (59 in 5 min); post-restart: PASS.
- **Operator decision:** alert **and auto-restart** when the feed is unconsumable (audio/video corruption or failure).
- **Done (repo, committed, NOT INSTALLED):** `ffmpeg-capture-watch.sh` now also checks (a) ATEM audio wedge — 1 Hz PCM samples (XRUN state /
  appl_ptr frozen) + `journalctl -a` xrun count, 2 consecutive bad polls (~70 s) → restart; (b) encoder output stalled (progress out_time not
  advancing >15 s) → restart at once; (c) frozen input video (>30% dup frames per poll) x2 → restart. Same rate limits (≥180 s apart, ≤4/h).
  Writes `~/.local/state/soundbooth/capture-watch.json`; dashboard `GET /api/capture-health` (`app/capture_watch.py`); livestream widget
  shows a red banner (problem now / limit reached) or amber (auto-restarted in last 15 min); stale file → amber "watchdog not reporting".
  Tested: dry run vs live (ok), fakes for audio wedge / frozen video / stalled encoder (all fail+would-restart), healthy fakes (ok). Banner not
  yet seen rendered (needs backend restart).
- **AFTER SERVICE (install):**
  1. `cp ~/bin/soundbooth-health.sh{,.bak-20261108} && cp audio-routing/scripts/soundbooth-health.sh ~/bin/`
  2. `cp ~/bin/ffmpeg-capture-watch.sh{,.bak-20261108} && cp audio-routing/scripts/ffmpeg-capture-watch.sh ~/bin/ && systemctl --user restart ffmpeg-capture-watch`
     (restarts only the watcher, not the capture)
  3. restart the dashboard backend, reload the livestream widget; check banner with a fake state file; then update SYSTEM-STATE (watchdog section).
- **Likely cause (hypothesis, from data):** this morning's capture started at 0.16x speed and duplicated ~470 video frames (~16 s) in its first
  minute — right after boot, with everything launching at once. Audio input queue `-thread_queue_size 8192` × 94-frame packets ≈ **16 s**: ffmpeg's
  scheduler keeps audio/video in timestamp step, so with video ~16 s "behind" it stops pulling audio, the queue fills, the ALSA demux thread
  blocks, and the 2 s ALSA buffer overflows every cycle (self-sustaining). Restart on a settled system: 1 dup, 0 xruns. 11-01 had ~300 startup
  dups and only 13 xruns (below the tipping point). Mitigations to try: delay capture start after boot until video is flowing; smaller audio
  thread_queue; `-use_wallclock_as_timestamps 1` on both inputs. The watchdog covers it meanwhile (auto-fix ~2-3 min after boot).

## 2026-11-01 — Booth app slots + numbered bar buttons (INSTALLED, committed ab056c1)
- `sway-slot.sh <app>` (installed in `~/bin`): base layout **FreeShow | Spotify | panels** (panels = camera/livestream/ops widgets); overlays swap in per slot, one at a time: **left** (over FreeShow) Web, Terminal; **middle** (over Spotify) Claude; **right** (over panels) Files. Geometry: left 0,36 1640x1404; middle 1640,36 860x1404; right 2512,36 928x1404.
- Bar: left = `1 FreeShow 2 Spotify 3 Panels 4 Claude 5 Web 6 Terminal 7 Files` + Apps; centre = Help, Hide, Windows, Close; right = clock/Logout/Restart/Shutdown. Keys Super+1..7 match; Super+8 dashboard ws, Super+9 Recording/Schedule/Chat ws, Super+0 booth. `docs/sway-keys.md` updated.
- Claude gap fix: old script used x=1800 (Spotify column starts 1640). New Claude/Terminal launches use `foot -o resize-by-cells=no` so they fill the slot exactly; the already-running gnome-terminal Claude session snaps to character cells (854x1396) until restarted.
- Not done: active-tab highlight on the bar.

## 2026-11-01 — Widgets drift off DP-1 when the bar/area changes (workaround INSTALLED)
- Restarting waybar or `swaymsg reload` drags the sticky floating widgets (camera/livestream/ops) off DP-1 (seen at x~4961). `~/bin/sway-fix-widgets.sh [delay]` puts them back; sway config runs it via `exec_always` after reload. Manual run: `~/bin/sway-fix-widgets.sh 0`. A systemd drop-in now runs it after every waybar start: `~/.config/systemd/user/waybar.service.d/fix-widgets.conf` (copy in `audio-routing/systemd/waybar-fix-widgets.conf`), so a manual restart is covered too.

## 2026-11-01 — Bar: Hide / Windows buttons (INSTALLED)
- **Hide** (`sway-hide-window.sh`) sends the focused window to the Sway scratchpad (refuses FreeShow Primary/Stage and ffplay). **Windows** (`sway-recall-window.sh`) lists hidden windows in a zenity picker and restores the chosen one. Installed to `~/bin`; waybar reloaded with SIGUSR2.

## 2026-11-01 — Waybar: single instance, 2x text, bar is 36 px (INSTALLED)
- Two waybars ran: `waybar.service` (systemd user unit) + the sway `exec_always sh -c 'pkill -x waybar; exec waybar'`. Sway now does `exec_always systemctl --user restart waybar.service`; reload via `systemctl --user reload waybar` or `pkill -SIGUSR2 waybar`.
- Font 13px -> 26px; the bar renders **36 px** tall (config `height` 36). Everything that sat at y=24/28 moved to **y=36**: floating widgets (camera/livestream/ops rules in sway config, `sway-booth-layout.sh`, `start-widget-*.sh`), Claude terminal, file browser; livestream/Claude/file-browser heights now 1404.
- `swaymsg reload` pushes sticky floating widgets off DP-1 -- re-run `sway-booth-layout.sh` (Super+Shift+L) afterwards. Installed to `~/bin` and `~/.config/{sway,waybar}`; sway config backup `config.bak-20261101b`.
- Web browser (Vivaldi, app_id `vivaldi-stable`) now opens **floating, centered, 1400x900 on the current workspace**; the old `assign ... workspace web` hid it (bar has no workspace switcher). `web` workspace still exists but is unused.
- Added `sway-restart.sh` (Restart button, zenity confirm -> `systemctl reboot`).

## 2026-11-01 — Sway bar replaced with waybar (hover highlight)
- swaybar can't do hover, so DP-1 bar is now **waybar** (apt `waybar`). Config `audio-routing/sway/waybar/{config.jsonc,style.css}`, installed to `~/.config/waybar/`.
  Sway config starts it via `exec_always` (swaybar `bar {}` block removed; old live config backed up to `~/.config/sway/config.bak-20261101`).
  Left: Terminal/Claude/Files/Apps/Help/Close. Right: clock, Logout, Shutdown. Hover = blue (Shutdown red). `sway-bar-status.py` is now unused.
- Live: waybar running. Edit config then `pkill -SIGUSR2 waybar` to reload (don't `pkill -n waybar`).

## 2026-11-01 — Sway bar: Shutdown button added
- Bar had no way to power off. Added `sway-shutdown.sh` (zenity confirm -> `systemctl poweroff`) and a "Shutdown" button after "Logout" in `sway-bar-status.py`.
  Repo copies in `audio-routing/scripts/`, installed to `~/bin`. **Not live until the bar reloads** (`swaymsg reload` or next Sway login); not reloaded to avoid disturbing a live service. Uncommitted.

## 2026-10-25 — Operator clarifications (boot check)
- USB layout confirmed as already in SYSTEM-STATE: PreSonus on system USB (bus 3), ATEM on the Renesas card (bus 5). Board takes audio over analog and USB.
- FreeShow dev confirmed templates are assignable by type. **TODO (not live):** replace the `{meta_title}` workaround with a per-category template; consider 1.6.6. Back up Shows + Config first.
- Committed `.claude/skills/frontend-design` (`99812ec`). Unpushed.

## 2026-10-25 — Livestream audio recorder (USB 33/34 -> FLAC) built and installed
- Details in SYSTEM-STATE ("Livestream audio recording"). Tested while idle: 12 s FLAC (decodes, header OK), follower logic against a fake
  relay (auto-start, hand-stop holds, next stream restarts, stops after grace), API start/stop, Board Recording exclusion, health PASS.
- **Not yet seen:** a real service end to end; the panel card in a browser (dashboard restarted, JS served live - reload the panel);
  bandwidth over a full hour on the shared USB link (watch overruns/usb_errors in the first few services).
- Board Recording -> stream recorder exclusion only checked one way in code (stream start refuses while Board Recording runs).

## 2026-10-25 — Recording button disabled: follower hung at boot (FIXED)
- `atem-record-follow` blocked forever in `connect()` (pyatem `loop()` waits for a packet, so the deadline never fired on a silent ATEM).
  State file stayed at Oct 18 -> widget said "unknown" and disabled Start Recording. Fix: SIGALRM-bounded connect (`atem-record.py`, copied to
  `~/bin`, follower restarted while idle). Widget button now stays enabled when status is unknown (manual start/stop uses its own ATEM session).
- Autostart with the stream unchanged. Not yet seen: a real service with the new connect timeout; widget click not tested in a browser.
- Consider a health WARN when the state file is stale (>30 s) while the follower is active.

## 2026-10-25 — AFTER SERVICE checklist (Spotify 50% + layout INSTALLED to ~/bin after service, backups *.bak-20261025; FreeShow GPU: config flag now false, restart pending)
- **Spotify 50%**: `audio-routing/scripts/ensure-audio-routes.sh` now has `SPOTIFY_VOLUME_PCT` (default 50) for the Spotify stream and the
  WirePlumber "Music" restore level; other software stays at `SOFTWARE_VOLUME_PCT` (33). Install: `cp` to `~/bin`, then
  `systemctl --user restart ensure-audio-routes`. (Live now: Spotify node set to 0.50 by hand with `wpctl`; Spotify resets it on its own.)
- **Layout**: Spotify was 700 px and cut off its volume control. Operator approved 860 px (FreeShow 1640). Applied live with a sway resize;
  `sway-booth-layout.sh` default `BOOTH_FREESHOW_W` is now 1640 so the layout survives a rerun. Install to `~/bin`.
- **FreeShow GPU**: set `disableHardwareAcceleration` back to `false` (operator turned it on to silence the warning). Steps are in the
  entry below; operator wants it ON again. Close FreeShow first (it rewrites config.json on exit), back up config.json, restart via
  `~/bin/start-freeshow.sh`, check `gpu_compositing=enabled` and that Primary/Stage are not black; roll back if they are. The
  GPU-health warning will probably return (false alarm, see 2026-10-22). Upstream: ChurchApps/FreeShow issues #3900 (Kubuntu 1.6.6/1.6.7b, same warning, GPU in use, probably cosmetic) and #3831 (NVIDIA, decode stays on CPU).

## 2026-10-25 — Design decision: keep the encode on this one PC (two-computer split considered, not pursued)
- Operator: **ATEM SRT support is poor** (so native ATEM streaming is not an option) and the **network stack appears unreliable**.
- Consequence: a split (second machine doing capture + encode) would put the TV leg and/or the encoded stream on the LAN, replacing a local
  USB path with the least trustworthy link. The ATEM's USB/HDMI output can feed only one machine, and the TV leg runs through the DP-4 HDMI
  extender on this PC. Not worth the rewiring, second-box upkeep (replicability, dashboard, health) or new failure points.
- Path instead: read the encoder-speed/drops log from the next service, then tune presets / VAAPI on one leg, then the AM4 CPU drop-in
  (B450M Pro4). Only revisit a dedicated encoder box for isolation reasons, and only a direct-attached one (no network between capture and TV).
- Operator's encode philosophy: maximum quality, minimum encoding per target (TV: libx264 superfast crf 18; stream: libx264 medium CBR 6000k).

## 2026-10-25 — Encoder health logging (INSTALLED, first data at the next livestream)
- `start-ffmpeg-capture.sh` now passes `-progress $XDG_RUNTIME_DIR/ffmpeg-capture-progress.log -stats_period 5` (tmpfs, truncated at each start).
  Applies the next time ffmpeg-capture really starts (capture was in its ATEM-off restart loop, no encode running, when installed).
- `stream-cpu-sampler.sh` reads the latest block into new CSV columns `ff_speed, ff_drop_frames, ff_dup_frames, ff_fps`; `stream-service-report.sh`
  prints min/avg encoder speed and cumulative dropped frames. **Speed < 1.0x or rising drops = the encoders are starving.** Not yet verified
  against a real capture (tested with a fake progress file and a synthetic ffmpeg run). Backups `~/bin/*.bak-20261025b`.
- Encode design is intentional (operator: maximum quality, minimum encoding per target): TV leg `libx264 superfast crf 18 (max 20M)`, livestream leg
  `libx264 medium CBR 6000k`, one capture split two ways. No settings were changed. Today's journal had no "Thread message queue blocking"/overrun
  warnings during the service, weak evidence the encoders kept up despite load1 up to 20.
- Candidate (not applied): VAAPI H.264 on the WX 3200 for one leg; AM4 CPU upgrade (B450M Pro4; check ASRock's CPU support list vs BIOS) if the log shows starvation.

## 2026-10-25 — CPU during service + ATEM capture loop (findings)
- **Today's live service (09:23-10:48, from `cpu-sample-20261025.csv`)**: ffmpeg-capture averaged **430%** CPU (max 481%) on the 12-thread
  3600X, load1 up to **20.4**, idle min **16.7%** - the box was saturated at peaks, consistent with the choppy output seen live. The warn
  threshold in the report is 700% for the capture alone, so that alarm would not have fired. FreeShow was not measured separately.
- `stream-cpu-sampler.sh` now also logs `freeshow_cpu_pct`, `xwayland_cpu_pct`, `top_other` (appended columns; report/housekeeping parse by
  column name, unaffected). Installed to `~/bin` (backup `.bak-20261025`); takes effect at the next livestream (started by
  `livestream-autostart.sh`). Post-service idle snapshot: FreeShow ~235%, Xwayland ~30%.
- **ffmpeg-capture restart loop (benign, expected while gear is off)**: since 11:09:32 `/dev/video0` is missing -> `start-ffmpeg-capture.sh`
  waits ~58 s, exits, systemd restarts it (counter ~51 by 12:06); ffmpeg-display/ffplay on DP-4 restarts with it ("bind failed: Address already
  in use" for a few seconds each cycle). Kernel log: ATEM (usb 5-1) AND PreSonus (usb 3-1) disconnected in the same second (11:09:32), i.e.
  both powered down by the operator after service (confirmed), not a USB fault; the ATEM still answers on the network. Check whether the loop stops once the
  ATEM is powered back on; if the gear was NOT powered off, treat as the USB-drop problem (see memory: PreSonus USB instability).

## 2026-10-25 — FreeShow "Smart" (AI) option: investigated, parked (not in use)
- Settings -> Smart: mic -> local speech-to-text (Nemotron via sherpa-onnx) -> LLM (Anthropic/OpenAI/Google/Ollama) that suggests/auto-presents
  scripture ("Auto present" confidence levels), plus a chat panel for slide/overlay/template edits (chat needs no mic or STT).
- Operator's config: `settings.json` `ai.enabled=true`, LLM anthropic `claude-haiku-5-5`, STT engine nemotron; Claude key saved in
  `~/.config/freeshow/ACCESS.json` (`secrets.aiProviders.anthropic`). It did nothing because the Nemotron model (~680 MB from Hugging Face +
  a small VAD file) is not on disk, so STT never starts and the LLM is never called. No model files found anywhere on the machine.
- Also missing: a usable mic. Only input is the motherboard analog jack; the PreSonus capture is broken via PipeWire (see memory note), so
  the house mix is not available as a source.
- Privacy: with a cloud provider the transcribed speech is uploaded to the provider. Ollama would stay local.
- Decision (2026-10-25): operator sees no use for it now. Do not spend time on it unless asked; consider turning Smart off and removing the
  stored key if unused.

## 2026-10-25 (after service) — Spotify volume guard + FreeShow relaunch layout (INSTALLED)
- **`spotify-volume-guard.service`** (new; `audio-routing/scripts/spotify-volume-guard.sh`, enabled, in `soundbooth.target`, health-checked):
  reacts to `pactl subscribe` sink-input events + a 10 s sweep and lowers any Spotify stream above `SPOTIFY_VOLUME_PCT` (50) to it; never
  raises, never touches other apps. Tested with a fake "spotify" stream on LocalLive (100% -> 50% in ~3 s). `ensure-audio-routes.sh` also
  uses 50 for Spotify.
- **Test mishap, fixed**: a first test pointed the guard at `ffplay` (`SPOTIFY_GUARD_APP=ffplay ... --once`) and really lowered the program-TV
  ffplay stream from 100% to 50% for ~8 s (stream was off air); restored to 100% right away. Never test the guard against a real
  non-Spotify stream.
- **`start-freeshow.sh`** now reruns `sway-booth-layout.sh` ~3 s after the FreeShow window appears (only when Sway is >2 min old), so a
  relaunch no longer leaves Spotify left / FreeShow right at 1250 px each. Backups of replaced `~/bin` files: `*.bak-20261025`.
- Operator confirmed the 860 px Spotify width is good (volume control no longer cut off).
- Operator: hardware acceleration improved FreeShow performance (my CPU-% comparison was not the right measure).

## 2026-10-25 (after service) — FreeShow hardware acceleration back ON: verified
- Closed FreeShow, backed up config (`config.json.bak-20261025`), restarted via `start-freeshow.sh` with `disableHardwareAcceleration: false`.
  Log: `gpu_compositing/rasterization/webgl/video_decode = enabled` at t=10s; no GPU-process crashes; Primary (DP-2) and Stage (DP-3)
  render slides, not black. The GPU-health warning returned (probe=false) and shows a modal "Hardware video decoding is unavailable" - known
  false alarm (upstream #3900), click the check to dismiss.
- CPU unchanged: FreeShow renderer/GPU procs ~108% + ~92% vs ~117% + ~83% in software mode, so hardware decode is NOT actually
  reducing CPU; benefit is compositing only. Check playback of an H.264 clip if choppiness persists.
- After the restart sway put Spotify left / FreeShow right at 1250 px each; `sway-booth-layout.sh` fixed it (FreeShow 1640, Spotify 860).
  Consider running the layout script from `start-freeshow.sh` or the guard when FreeShow is relaunched.

## 2026-10-25 — FreeShow hardware acceleration is OFF by operator choice (diagnosed)
- `~/.config/freeshow/config.json` has `"disableHardwareAcceleration": true`. The operator set it via Settings -> "Disable hardware
  acceleration" to silence the 1.6.x GPU-health warning (confirmed by the operator). Effect: `app.disableHardwareAcceleration()` at
  launch = no GPU process, software compositing (`--disable-gpu-compositing`), FreeShow's own VA-API switches skipped (they are gated
  on that flag), our `--enable-features=VaapiVideoDecoder` is moot, and the GPU-health check no longer runs (warning hidden, not fixed).
- The warning itself is the `mediaCapabilities powerEfficient` probe (see 2026-10-22 entry); VA-API/radeonsi works. Separate issue
  to rule out before re-enabling: GPU process launch failures (`error_code=1002`, Oct 22 18:56, killed FreeShow + Spotify) and
  exit 139/512 loops (Oct 18, GNOME). Next: throwaway headless-Sway test with accel ON (separate user-data-dir) to see if the GPU
  process is stable; only then flip the toggle back and restart FreeShow (not while live).

## 2026-10-25 — FreeShow hardware acceleration: ROOT CAUSE found, re-enabled by operator
- Cause of the "hardware acceleration not working" warning, software compositing and CPU bursts (slow screen updates, choppy stream while
  live): `~/.config/freeshow/config.json` had `"disableHardwareAcceleration": true`. FreeShow logs "Hardware Acceleration Disabled" at startup and
  its `[GPU-STATUS]` lines read `gpu_compositing/gpu_rasterization/video_decode=disabled_software`. The 2026-10-22 headless-Sway test used a fresh
  config (default enabled), which is why it looked fine there. Who/when it was disabled is unknown (guess: the 10-04 GPU-loop incident, whose cause was the
  removed `--use-gl=desktop` flag). Edit only with FreeShow closed (it rewrites config.json on exit).
- Operator set it to `false` and restarted FreeShow (10:54). Verified: the GPU process now holds `/dev/dri/renderD128`, `gpu_busy_percent` 10-60%.
  **Still to confirm:** Primary + Stage outputs are not black; slide-change CPU vs the earlier ~5-core bursts (steady state now ~1 core with something on
  screen); the `[GPU-STATUS]` line (this launch's stdout was not in the journal). Roll back = set `true` + restart.
- Same day, live: stream looked choppy, back-TV audio slightly late, FreeShow screen updates slow. CPU: load 8-17 on 12 threads, CPU pressure ~16%;
  `ffmpeg-capture` ~430-510% **continuously, even with the relay stopped** (the stream leg is always encoded). Idea: encode the stream leg only while
  streaming (frees ~4 cores for FreeShow/ffplay between and before services). Not done.
- First real run of the stream-audio recorder: 82 min FLAC, 672 MB, 0 overruns, 0 USB errors, auto start/stop OK.

## 2026-10-22 — FreeShow "hardware acceleration not working" warning (investigated, NOT fixed)
- FreeShow 1.6 (Electron 37 / Chrome 138) logs `[GPU-HEALTH] degraded: issue=video-decode ... probe=false` (journal, ~25 s after
  start). Its probe is `mediaCapabilities.decodingInfo(avc1.640028 1080p).powerEfficient`, which is false. GPU compositing/video_decode
  report `enabled`, the radeonsi VA driver opens in the GPU process, and `ffmpeg -hwaccel vaapi` decodes H.264 High at ~14.6x.
- Reproduced in a throwaway headless Sway (fresh `XDG_CONFIG_HOME`, no booth outputs touched). Playback works (0 dropped frames) but no
  GPU decode-engine activity, so decode is software. Flags tried, none changed the probe: `--enable-features=VaapiVideoDecoder`,
  `VaapiVideoDecodeLinuxGL`, `AcceleratedVideoDecodeLinuxZeroCopyGL`, `--use-angle=gl`, `--use-angle=gl-egl` (worse: software
  compositing), `--disable-gpu-sandbox`, `--ignore-gpu-blocklist`, `--ozone-platform=wayland`, `--disable-features=UseSkiaRenderer`.
- Same under Sway; unknown whether GNOME differed (FreeShow stdout was not kept there). Practical mitigation: H.264 media via
  `convert-for-freeshow.sh` (CPU decode of 1080p H.264 is cheap); next idea: check CPU use during real playback.

## 2026-10-22 — Sway: Close/Help buttons, Claude hidden again (PREPARED; Sway config not reloaded)
- Floating foot had no way to close it. Added bar buttons **Help** and **Close** (Close only closes a focused foot/zenity window),
  `Super+Q` (kill focused), `Super+H` (help sheet = `docs/sway-keys.md` via `sway-help.sh`). Layout script hides the Claude terminal
  again (Super+5 / bar "Claude" brings it back; `BOOTH_SHOW_CLAUDE=1` to show). Scripts copied to `~/bin`; the bar
  needs a Sway reload/restart and the config needs `Super+Shift+C` to take effect - do this when not live.
- **IDEA / TODO: a "Help" workspace** (how-to space): key commands, booth/monitor layout diagram, the Claude window, quick
  how-tos for volunteers. Not built yet; `docs/sway-keys.md` is the seed.

## 2026-10-22 — Sway login usability fixes (UNTESTED on a real login)
- Reported: after Sway login the terminal is hidden, no way to launch apps / log out, no mouse cursor, and GNOME not selectable.
- Found: AccountsService `Session` was `sway`, so GDM autologin went straight to Sway (no greeter). Claude terminal was parked
  in the scratchpad on purpose (Super+5 only) and the config was keyboard-only.
- Done: AccountsService Session/XSession set to `ubuntu` (next boot/login = GNOME; Sway = pick it from the greeter gear, or
  `busctl call org.freedesktop.Accounts /org/freedesktop/Accounts/User1000 org.freedesktop.Accounts.User SetSession s sway`).
  Clickable bar (`sway-bar-status.py`: Terminal/Claude/Files/Apps/Logout), `sway-app-menu.sh` (zenity launcher, Super+D),
  `sway-logout.sh` (Super+Shift+E), foot floats on Super+Return; layout script now SHOWS the Claude terminal after the layout
  (`BOOTH_HIDE_CLAUDE=1` to hide). Cursor: `seat seat0 xcursor_theme Adwaita 24` + `~/.config/environment.d/90-sway-cursor.conf`
  (WLR_NO_HARDWARE_CURSORS=1; cause not confirmed - sway was VT-suspended so inputs could not be inspected). Backup `config.bak-20261022`.

## 2026-10-18 FreeShow: title line only for shows that have a title (workaround; feature request filed upstream)

- Problem: the output style's metadata template printed `{show_name}`, so every show (PDFs, sermon slides) got a title line at the bottom.
  FreeShow has no per-category metadata display (per-show only). Operator filed a feature request (per-category default).
- Done (FreeShow closed and restarted, backup `~/freeshow-backups/pre-meta-title-20261018.tar.gz` of Shows + Config): `Config/templates.json`
  template `metadata` now shows `{meta_title}` (the show's Title metadata field). Added a Title to 7 song shows that had none (Calling on the
  Name, Hymn of Heaven, I Pledge Allegiance to the Lamb 3, Michel Funeral, Praise, Run to the Father, palm sunday). Left alone: `Unnamed`,
  `Unnamed 2` (no title -> no line), 2 presentation shows that have titles ("go make disciples", "Prep time 2" -> still show a line; clear their
  Title field if unwanted). 60 converted + 15 presentation shows have no title -> no line.
- NOT yet seen on screen: check one lyric show (title appears on the first slide) and one PDF/converted show (nothing). If `{meta_title}`
  renders blank for lyrics on 1.6.4 (an old 1.5.8 bug did this), restore `templates.json` from the backup or pick the value from the template
  editor's right-click dynamic values. FreeShow 1.6.6 is out (booth runs the 1.6.4 .deb).

## Installed 2026-10-18 after the service: Super+5 Claude terminal overlay

- Spotify ("audio panel") fills the whole right tile column (x 1800-2500); the Claude terminal is a scratchpad overlay over that column,
  toggled with Super+5 (tested show/hide/show). Files (Super+4) covers the widget strip; the two do not overlap.
- Files: `sway-claude-terminal.sh` (new), `sway-booth-layout.sh` (parks the terminal BEFORE the rebuild; first version parked it after and
  left gaps in the tiles; `BOOTH_TILE_CLAUDE=1` restores the old column), `sway/config` (`bindsym $mod+5`). Config backup:
  `~/.config/sway/config.bak-20261018b`. Login autostart path (layout script parks the terminal) not yet tested on a real login.

## 2026-10-18 service incident — ATEM recording did not auto-start

- Stream went live 09:23; the ATEM did not record. `atem-record-follow` logged "start recording" at 09:23/09:24/09:25 with no effect and its
  state file still showed the ATEM as of 6 days earlier (filename "Follower test", recording False). Its ATEM session (up since 2026-10-11)
  had gone stale; a fresh connection (`atem-record.py status`) saw the truth. Operator started recording by hand on the ATEM.
  Follower restarted 09:26 (before "no system changes" was requested): it re-synced and adopted the running recording.
- **Fix installed 2026-10-18 10:42 (after the service)** in `~/bin/atem-record.py`: reconnects after 2 start attempts that did not produce a
  recording, and refreshes an idle session older than 4 h. Tested: stopped the follower, ran a test follower against a fake "live" unit
  (`ATEM_RECORD_RELAY_UNIT`) -> it started the ATEM recording; stopped it by hand; the real follower is running again. (The test left a
  ~40 s recording on T9 named like the service file.) The reconnect branch itself can only be exercised by a real stale session.
- Possible extra: health WARN when the follower's view disagrees with a fresh `atem-record.py status`.

## 2026-10-18 — summary of the day (details in the sections below; SYSTEM-STATE updated to match)

- Stream quality step 1 live (5000k, `medium`); first look under load: ~420% CPU, no drops; health "encode heavy" threshold now 700%.
  **Still to do:** watch a full service, then step 2 (6000k) a week later; cap 6000k.
- Livestream widget: countdown panel + Change editor (weekly + one-time start), Start/Stop Recording button, buttons on the status
  rows, full-height right column. Cockpit left column: camera + Ops tabs (Health | Services | Troubleshooting).
- PTZ: fixed the camera "did not answer in time" failures (one persistent VISCA connection + lock). Operator confirmed it works.
- Files overlay on Super+4; FreeShow tile 1800 wide; second-camera plan written (`docs/second-camera-plan.md`).
- Untested on a real login: autostart of `ops` and the Files overlay. Second-camera open items remain (docs note).
- Pushed to origin/main (`9e504ae` and earlier today's commits).

## 2026-10-17 — Sway Files overlay (Super+4)

- [x] **Super+4 shows Nautilus over the right-hand widget strip** (x 2512, 928 x 1408, topmost over the
  sticky widgets) and pressing it again hides it; works from any workspace, booth tiles untouched.
  Nautilus lives in Sway's scratchpad, started hidden at login (`sway-file-browser.sh --no-switch`).
  Replaced my first attempt (a separate `files` workspace) at the operator's request: files and the
  widgets are never needed at the same time. Script: `audio-routing/scripts/sway-file-browser.sh`
  (installed to `~/bin/`). Live-tested show/hide + geometry; login autostart not yet tested on a real
  Sway login. Config backup: `~/.config/sway/config.bak-20261017`.

- [x] 2026-10-18: livestream widget shows a countdown to the next auto-start under the Start button ("Starting…" while the
  autostart waits for the camera; "not armed" if disarmed; hidden while live). Backend adds `next_run_epoch` / `autostart_running`
  to `/api/livestream/schedule`. Seen rendered 2026-10-18. "Change" opens an editor: weekly days/time + arm/disarm, and a
  one-time event start (transient `livestream-once.timer` -> `livestream-autostart.service`; POST/DELETE
  `/api/livestream/schedule/once`). Widget also has a manual Start/Stop Recording button (POST `/api/atem/recording/{start,stop}` -> `~/bin/atem-record.py`;
  while live the follower restarts a stopped recording within ~1 min). Symbol: ↻ recurring, ① one-time (soonest of the two is shown).

- [x] 2026-10-18: left column = camera + **Ops tabs** (Health | Services | Troubleshooting, `widget-ops.html`, class
  `SoundboothWidgetOps`, 2512,796 460x620; Health tab badge = warn/fail count); right column = livestream widget 460x1408.
  Sway config (backup `config.bak-20261018`), `start-widget-panel.sh`, `sway-booth-layout.sh`, `sway-booth-guard.py`,
  `start-widget-livestream.sh` updated and installed to `~/bin`. Troubleshooting no longer autostarts on `panels` (Super+3).
  Login autostart of `ops` untested (needs a real Sway login).

- [x] 2026-10-18: camera widget stopped responding after Home + one preset ("camera did not answer in time"). Cause (reproduced):
  the PT12X tolerates one VISCA client at a time; the backend opened parallel connections (status poll + recall + drive
  resends) -> 5 parallel clients gave 14/50 failures, sequential 0/40. Fix in `dashboard/backend/app/ptz.py`: one global lock
  around all VISCA traffic (status / recall hold it across their sequence) + one retry on a late answer. Parallel test now 0 errors;
  tests/ptz-visca-test.py passes. **That was not the whole cause** — it still broke after Home + several presets. Real cause (seen in
  `ss`): the camera never closes its end of a connection we close, so each command on a fresh connection leaked a session
  on the camera (~10 FIN-WAIT-2 to :5678) until it stopped answering on :5678 (HTTP/RTSP/ping kept working; it recovered
  by itself after the dashboard restart dropped its sockets). Fix #2 in `ptz.py`: ONE persistent VISCA connection under the lock,
  reopened only on failure (frame-buffered reads, late ACK/completion drained). 4 threads x 40 status polls (480 inquiries):
  0 errors, one connection. Fake camera in the test now serves frames per connection. Not yet re-tried by the operator on the live widget;
  if it recurs, check `ss -tan | grep :5678` and whether CMP / the phone app also hold sessions.

## Plan (2026-10-15 — stream quality step-up; step 1 applied 2026-10-15, seen under load 2026-10-18)

- Live stream is 1080p30 x264 `fast`, 4000k CBR (matches Subsplash's *recommended starting* settings;
  their page also lists 6000/8000k in the recording-duration table, so higher rates are accepted).
- Operator's understanding: Subsplash passes the ingest bitrate through to viewers, no transcode
  (not verified by me — confirm with Subsplash support if it matters).
- **Operator decision: cap at 6000k.** Step weekly, between services: 4000k -> 5000k -> 6000k, and
  preset `fast` -> `medium` at the first step. Config: `FFMPEG_STREAM_VBITRATE` / `FFMPEG_STREAM_PRESET`
  (`~/.config/soundbooth/ffmpeg-srt.conf`; restart `ffmpeg-capture` + `ffmpeg-display`).
- After each service check: relay/capture restarts + SRT drops, CPU / dropped frames, viewer buffering
  reports. Revert = one config line. Recording cap on Subsplash: 7.5 GB / 8 h (~2.75 h at 6000k).
- Second camera (same PTZOptics model, balcony) via the ATEM is planned — see `docs/second-camera-plan.md`;
  4K deferred (ATEM Mini Extreme is HD-only).
- [x] Upload test 2026-10-15 21:05 (single TCP stream to Cloudflare, 3 x 25 s): ~5.1 MB/s (~41 Mbps)
  sustained, 0% ping loss, ~20 ms RTT. 6000k (~7.5 Mbps with SRT overhead) is ~15-20% of that.
- [x] **Step 1 applied 2026-10-15 21:06:** `FFMPEG_STREAM_VBITRATE=5000k`, `FFMPEG_STREAM_PRESET=medium`
  appended to `~/.config/soundbooth/ffmpeg-srt.conf` (backup: `ffmpeg-srt.conf.bak-20261015`);
  capture + display restarted. **NOT yet verified under load: the ATEM was off (`/dev/video0` missing),
  so capture is in its wait loop.** Next time the ATEM is on: confirm the `encode:` log line shows 5000k
  medium, CPU and drops are fine, then run a service. Step 2 (6000k) a week later if clean.
- [x] **Step 1 seen under load 2026-10-18 08:15** (ATEM on): ffmpeg-capture ~420% CPU (~4 of 12 cores, box ~56% idle),
  no drops/queue warnings in 20 min. Health WARN "encode heavy" threshold raised 300 -> 700% (`soundbooth-health.sh`).
  Still to confirm over a full service before step 2.

### Metric files stay small (2026-10-18)
- **After-service automation (2026-10-18):** `stream-cpu-sampler.sh [HH:MM hard stop, default 14:00]` now ends when the stream has ended
  (relay inactive 5 min after being live), then runs `stream-service-report.sh` -> `~/.local/state/soundbooth/service-report-YYYYMMDD.txt`
  (restarts / errors / drops in the relay, capture and display journals, CPU avg/max while live, ATEM recording state, health WARN/FAIL)
  and `stream-metrics-housekeeping.py --now` (summary row). Ask Claude to read that report for the go/no-go; viewer buffering
  and upload headroom still need a human. **Now started automatically (2026-10-18):** `livestream-autostart.sh` launches it as the transient
  unit `stream-cpu-sampler.service` once the stream starts OK (so Thursday/Sunday timer starts are covered; hand/dashboard starts are NOT -
  run `systemd-run --user --unit=stream-cpu-sampler ~/bin/stream-cpu-sampler.sh`). A second launch is refused while one runs. Hard stop 4 h
  after launch (arg: HH:MM or seconds). Tested as a transient unit against a scratch file; the autostart hook itself runs at the next timer start.
- `stream-cpu-sampler.sh` (30 s CPU/load samples, started by hand for a service; ends at a fixed time) writes
  `~/.local/state/soundbooth/cpu-sample-YYYYMMDD.csv` (~20 KB per service).
- `stream-metrics-housekeeping.timer` (Sun 13:00 + Thu 22:00, Persistent, enabled; `~/bin/stream-metrics-housekeeping.py`) appends ONE summary row per raw
  file to `stream-metrics-summary.csv` (kept; avg/p95/max capture CPU while live, min idle, max load) and deletes a raw file only
  after it is summarized AND older than 14 days (or oldest-first if raw files exceed 5 MB). Files touched in the last 10 min are left alone.
  Today's raw file: analyse it after the service; it is summarized at Sunday 13:00 and removed ~2026-11-01.

### Step 2 APPLIED 2026-10-18 10:59 (stream off, ATEM off)
`FFMPEG_STREAM_VBITRATE=6000k` (preset still `medium`) in `~/.config/soundbooth/ffmpeg-srt.conf` (backup `ffmpeg-srt.conf.bak-20261018-step2`);
`ffmpeg-capture` + `ffmpeg-display` restarted (capture is in its wait loop: no `/dev/video0`). **Not yet verified under load** - when the ATEM is next on,
confirm the capture log `encode:` line shows 6000k/medium and watch CPU/drops; start `stream-cpu-sampler.sh` for the next service and read its
report. Revert: set 5000k, restart the same two services. Operator chose to proceed without viewer feedback from the 5000k service.

### Step 2 (6000k) go/no-go — target Sunday 2026-10-25 or later (never while live)

After the 2026-10-18 service, apply only if ALL are clean (else stay at 5000k and note what failed):
- [ ] Relay/capture: no unexpected restarts or SRT drops —
  `journalctl --user -u ffmpeg-srt-relay -u ffmpeg-capture --since "Sun 09:00" | grep -iE "error|drop|reconnect|restart|queue"`
- [ ] CPU: no "encode heavy" health warning (fires at 700%; seen ~420%).
- [ ] Viewers: no buffering/stutter reports on Subsplash.
- [ ] ATEM recorded the whole service.
- [ ] Upload healthy on the 25 Mbps line (Oct 15 test: ~41 Mbps; 6000k ~ 7.5 Mbps with SRT overhead = ~15-20%).

**Result of the 2026-10-18 service (09:23-10:40, 5000k/medium; from `service-report-20261018.txt` + journals):**
- [x] Relay: one start/stop, 1:16:43 at speed=1x, 138,063 frames, avg 5,379 kbit/s, 3.0 GB, no errors/reconnects. Capture + display journals: no
  errors, drops or restarts during the stream.
- [x] CPU: capture avg 429% / p95 465% / max 483%, no "encode heavy". BUT whole machine: avg idle 20%, min idle ~5%, load1 avg 17 (max 26) on 12
  cores - thin margin at peaks (Vivaldi widgets, previews, sampler overhead). Preset drives x264 CPU, not bitrate, so 6000k adds little.
- [ ] Recording: FAILED to auto-start (stale follower session, see incident above); started by hand at ~09:26+, so the first minutes are missing.
  Fix installed after the service.
- [ ] Viewers: no feedback recorded yet (operator to say whether anyone reported buffering).
- [ ] Upload: nothing wrong seen on our side; Subsplash-side quality unknown.
Recommendation: go for 6000k during the week if viewers reported no problems; keep an eye on the CPU margin.

Apply (Mon-Sat, stream off, ATEM on for the check):
```
cp ~/.config/soundbooth/ffmpeg-srt.conf ~/.config/soundbooth/ffmpeg-srt.conf.bak-$(date +%Y%m%d)
sed -i 's/^FFMPEG_STREAM_VBITRATE=.*/FFMPEG_STREAM_VBITRATE=6000k/' ~/.config/soundbooth/ffmpeg-srt.conf
systemctl --user restart ffmpeg-capture ffmpeg-display
```
Then confirm the capture log `encode:` line shows 6000k + medium and watch CPU / dropped frames a few minutes.
Next Sunday: same checks. Subsplash recording cap 7.5 GB / 8 h = ~2.75 h at 6000k (~4 h at 4000k) — fine for a normal
service, would cut off a long event. Revert: set `FFMPEG_STREAM_VBITRATE=5000k`, restart the same two services.
6000k is the cap (operator decision): no step 3; later gains come from camera/lighting or a slower preset if CPU allows.

## Current State (2026-10-09 21:30 — GNOME verified after reboot; RDP enabled)

- [x] GNOME boot verified per handoff: session `ubuntu:GNOME`, sway-session inactive, apps autostarted
  on DP-1, no keyring/profile prompts, layout guard ok, health fails only from board/ATEM power-off.
- [ ] `hdmi-preview` hit its restart limit with DP-2 absent (ATEM off): after ATEM on, run
  `systemctl --user reset-failed hdmi-preview && systemctl --user start hdmi-preview`.
- [x] GNOME Remote Desktop (RDP, full control) enabled for the operator over Tailscale — see
  SYSTEM-STATE "Remote access". Not yet confirmed from the operator's client.
- Decision: stay on GNOME for Sunday; Sway Phase 3 live trial after the service.

## Current State (2026-10-09 night — Sway phase 2 built and tested headless)

- [x] **`audio-routing/sway/config` + `sway-session.target` + `hdmi-preview-grim.{sh,service}` +
  `sway-config-test.sh`** (real config run headless: 16/16 pass incl. unplug/re-plug of the DP-2
  stand-in, nothing shifts, Primary returns fullscreen). GNOME-only units are now
  `ConditionEnvironment=XDG_CURRENT_DESKTOP=ubuntu:GNOME`; `start-ffmpeg-display.sh` has a Sway
  branch (no xrandr DP-4 lookup). Installer deploys the config; `--check` in sync; GNOME unaffected.
- [ ] **Phase 3 (live trial) needs the operator at the booth** — checklist in
  `docs/sway-booth-plan.md`. Prereq: Claude sessions must not live only in the GNOME terminal
  (enable `claude-remote.service` or tmux) because logging out of GNOME ends them.

## Current State (2026-10-09 night — operator completed sudo items; Sway + Tailscale installed)

- [x] Operator did: Sway + tools installed (sway 1.11, swaybg, grim, wayvnc, python3-i3ipc; session
  `sway.desktop` present), Tailscale up (`soundbooth` = 100.86.108.70), apport/autorandr/venv-bak
  cleanup. Soak test of the USB swap running (operator monitoring).
- [x] **Camera widget: buttons greyed out after naming presets (operator).** Cause: any single failed
  status poll flipped the whole page to "unreachable" — the camera goes quiet for a few seconds after
  a recall / a preset write — and the grid was rebuilt every 3 s poll (can swallow a click). Fix in
  `widget-camera.js`: controls stay enabled until 3 polls in a row fail, no status poll for 4 s after
  our own command, grid rebuilt only when what it shows changes. 9 new test cases (all UI tests pass).

## Current State (2026-10-11 Sunday ~12:30 — power backup plan for the whole church)

- [x] Operator clarified the "backup system" question was about **power**, not data (they already have
  a NAS). `docs/church-power-backup-plan.md`: goals (clean shutdown vs keep running), critical-load
  tiers, options (UPS, portable generator + interlock, standby generator + ATS, battery, hybrid),
  cost ranges from residential guides (standby 20–22 kW $10–18k, 30 kW+ $18–30k+, Powerwall-class
  $13–16.5k, interlock $400–900, manual transfer switch $1–2.2k), church-specific issues, next steps.
  Sources are residential/low quality; commercial quotes needed. Linked from `ups-plan.md`.
  The data-backup doc is marked as data-only.

## Current State (2026-10-11 Sunday ~12:10 — repo is PUBLIC; backup plan drafted)

- [x] **`joelgraff/bethel-soundbooth-preliminary` was PUBLIC** (operator believed private; 0 forks,
  0 stars, no Pages). Switched to **private** (2026-10-11 ~11:37, verified via the API) and then
  pushed: `origin/main` = `f012f12`, 32 commits. History scan beforehand: no keys, tokens or
  passwords. The history up to 2026-10-04 had been publicly visible. Secrets in
  `~/.config/soundbooth/` are not in the repo (back them up separately, encrypted).
- [x] `docs/church-backup-plan.md`: whole-church backup design (3-2-1, immutable cloud copy, NAS +
  rotated drive, SaaS exports, bootable PC image), roll-out order, 3 cost levels (~$330–$600 one-time
  + ~$15–$20/mo; ~$760–$1,450 + ~$55–$95/mo; ~$1,610–$2,400 + ~$130–$220/mo — estimates, drive/UPS/
  SaaS prices not looked up), and the questions needed to size it.

## Current State (2026-10-11 Sunday ~11:50 — ATEM at 1080p30)

- [x] Operator set the ATEM video standard to **1080p30** (was 1080p24; read back from the ATEM:
  `video-mode mode=26 1080p30`) and its streaming quality to "HyperDeck Low". Capture re-attached by
  itself at 11:06:42 (USB re-enumerated): input mjpeg 1080p30 -> TV leg and stream leg 30 fps; stream leg
  measured **29.9 fps, 3991 kbit/s, High@4.0, keyframes every 2.0 s** (GOP = 2 x fps = 60). Capture
  ~3.3 cores, 0 drops. ATEM recording time available fell 413 h -> 158 h (30p records at a higher
  bitrate than 24p). Recorder follower reconnected on its own.
- The ATEM's own "streaming quality" only concerns its built-in RTMP streamer (Ethernet, service
  "Custom URL H.264" -> the Subsplash/StreamSpot ingest, currently idle): our stream goes through
  this PC's relay, not the ATEM's streamer, and the USB UVC output follows the video standard.
- Still unverified: A/V lip-sync at 30 fps (audio delay 0.25 s was tuned at 24 fps) and that the
  camera's SDI output rate matches (PT12X web UI) — judder if it is, e.g., 25/60.

## Current State (2026-10-11 Sunday ~11:45 — dashboard output tiles faster)

- [x] Tiles were stale-feeling: capture side = one frame per 2 s (`HDMI_PREVIEW_MIN_INTERVAL_SEC` 2.0;
  ffmpeg tiles 0.5 fps), browser polled every 2.5 s. Measured (stage screen changing 10x/s): DP-3 file
  updated exactly every 2.0 s. Now: screen-capture throttle 0.5 s, ffmpeg tiles 2 fps
  (`HDMI_PREVIEW_DP4_FPS` / `_LIVESTREAM_FPS`), grim 1 s, browser poll 1 s. Measured after: ~1.5–2
  updates/s per tile; preview pipelines ~50% of one core combined.
- **GNOME-specific weakness (unchanged):** Mutter ScreenCast is damage-based — a static screen produces
  no frames, and the throttle can drop the *last* frame of a change (tile stays on a mid-transition
  frame until the next change). 0.5 s makes that rare, not impossible. Sway's `grim` samples
  unconditionally, so it cannot go stale that way.
- Capture with a live camera picture: 3.2 cores, speed 0.998x, 0 drops (split encode).

## Current State (2026-10-11 Sunday ~11:30 — UPS plan saved)

- [x] `docs/ups-plan.md`: battery-backup proposal after the 10:34 outage (what to protect and in what
  order, sizing method, `nut` setup notes, BIOS "restore on AC power loss"). Proposal only — nothing
  bought; wattages still to be measured.

## Current State (2026-10-11 Sunday ~11:15 — root filesystem was 98% full: dashboard access log)

- [x] `/` (46 GB) at **98%**, 1.3 GB free. `/var/log/syslog.1` was **2.6 GB** (rotation 10-11): the
  dashboard's uvicorn access log, ~30 lines/s from the cockpit widgets/panels polling every 2–8 s.
  **Fixed at the source:** `dashboard/backend/run.py` now runs uvicorn with `access_log=False`
  (`DASHBOARD_ACCESS_LOG=1` re-enables). Verified: 0 request lines after the restart.
- [ ] **Needs root (operator):** the space is not freed yet. Biggest: `/var/lib/snapd` 6.1 GB (old snap
  revisions), `/var/log/journal` 4.0 GB, `syslog.1` 2.6 GB, `/var/crash` 118 MB (apport reports of the
  shutdown crashes). Suggested: `sudo rm /var/log/syslog.1`; `sudo journalctl --vacuum-size=500M` and
  `SystemMaxUse=500M` in `/etc/systemd/journald.conf.d/`; remove disabled snap revisions
  (`snap list --all | awk '/disabled/{print $1, $3}'` then `sudo snap remove NAME --revision=REV`);
  `sudo rm /var/crash/*.crash`.

## Current State (2026-10-11 Sunday ~10:55 — after a power outage: split encode live, recorder follower fixed)

- [x] **Power outage + failed reboot at 10:34** (operator). Machine back up 10:37 in GNOME; remount rw
  after the journal recovered; health 50/0/0 once the FOH bridge restarted itself. **Today's ATEM
  recording was cut by the outage** (started 10:26:50, so it covers only ~8 min of the service in any
  case; the file on T9 may be unplayable — check it from the ATEM/Mac).
- [x] **Bug found and fixed in my recorder follower:** `pyatem`'s `loop()` blocks until the ATEM sends a
  packet; an idle ATEM sends none, so with nothing recording the follower would never have reached its
  "stream live -> start" check (it only worked while a recording was producing packets). Now a reader
  thread runs the receive loop and the decisions run on a timer. Verified: state file updates every
  5 s idle; **real start/stop cycle** on the ATEM using an always-active unit as a stand-in for the relay
  (`ATEM_RECORD_RELAY_UNIT`, `ATEM_RECORD_NAME`, `ATEM_RECORD_STOP_GRACE_SEC` are test overrides).
- [x] **Encoder split is live** (`FFMPEG_ENCODE_MODE=split` in `ffmpeg-srt.conf`, backup
  `.bak.20261011-1050`): TV leg superfast CRF 18; stream leg tapped on :5003 = H.264 High@4.0 1080p24
  4033 kbit/s, keyframes every 2.0 s. Capture process ~1.3 cores. Not yet seen through Subsplash —
  needs a test stream (Subsplash must accept High profile CBR; their 1080p profile says it does).
  Rollback: `FFMPEG_ENCODE_MODE=x264` + `systemctl --user restart ffmpeg-capture`.

## Current State (2026-10-11 Sunday ~10:40 — ATEM records to disk automatically)

- [x] ATEM was **not recording** mid-service. Started it at 10:26:50 on operator's go (file
  `Service 2026-10-11`, disk T9, ~413 h free), verified duration counting.
- [x] **Record-to-disk follows the livestream** (operator policy): `atem-record.py` +
  `atem-record-follow.service` (enabled, running; adopted today's recording, so it stops ~2 min after
  the stream ends). Ethernet + USB-link fallback both verified read-only. Livestream widget shows a
  "Recording to disk" line (screenshot-verified); health `atem-record` (+4 tests, 50/0/0 now);
  installer creates the pyatem venv and enables the unit. See SYSTEM-STATE "ATEM record-to-disk".
- [ ] Watch at end of service: recording stops ~2 min after the stream ends
  (`journalctl --user -u atem-record-follow`). Then switch on the split encode (below).

## Current State (2026-10-11 Sunday ~10:00 — overflow audio fixed; split encode ready to switch on)

- [x] Overflow TVs "a bit quiet": HDMI sink (DP-4 audio) was at 40%. Raised live to 100% in steps
  (09:46); `start-ffmpeg-display.sh` now sets it every start (`522c0f9`). Operator: "great".
- [x] Operator decisions: **no audio changes** to the stream; **livestream improvements go in at the end
  of the service.** Subsplash 1080p live profile (their help article 9085541): H.264 High@4.0,
  2800–4000 kb/s CBR, 2 s keyframes, AAC 160 kb/s 48 kHz. We sent Main@4.0 4500k low-delay.
- [x] **`FFMPEG_ENCODE_MODE=split`** added to `start-ffmpeg-capture.sh` (repo, **not installed, conf still
  `x264`**): TV leg (:5000/:5002) superfast zerolatency CRF 18 (max 20M); stream leg (:5003 relay,
  :5001 tile) `fast` High@4.0 CBR 4000k, B-frames, look-ahead. Measured on real 1080p24 footage: stream
  4.13 Mbit/s SSIM 0.978 vs old 4.64 Mbit/s SSIM 0.973; TV leg SSIM 0.982; ~2.8 cores total (old ~1.9).
  End-to-end test on spare ports 5100–5103: both legs decode, 4.05 Mbit/s CBR on the stream leg.
- [ ] **Switch at end of service:** install script; in `~/.config/soundbooth/ffmpeg-srt.conf` set
  `FFMPEG_ENCODE_MODE=split` (backup first); restart `ffmpeg-capture` (its ExecStartPost re-attaches
  display/relay). Rollback: `FFMPEG_ENCODE_MODE=x264` + restart. Then a Subsplash test event.

## Current State (2026-10-11 Sunday 08:45 — FOH screens showed the desktop: FreeShow Primary at 640x480)

- [x] **Cause:** my display-layout-guard "FreeShow main -> home" rule matched FreeShow's *output* windows
  while they were still titled "FreeShow" (startup), resized the Primary output to 1200x900, FreeShow
  persisted that, and then recreated Primary at its minimum 640x480 on every start (window managers
  can't resize it). DP-2 therefore showed the bare desktop into the ATEM / FOH screens.
- [x] **Fix:** stopped the guard; quit FreeShow; corrected `Primary.bounds` in
  `~/.config/freeshow/settings.json` (backup `.bak.20261011-0830`) to 3440,0 1920x1080; relaunched with
  `start-freeshow.sh`. Primary/Stage now 1919x1079 at DP-2/DP-3 origins, program feed on DP-4 shows the
  lyrics keyed over the camera. Guard rule now waits until every active output has its own titled window
  (+3 tests) and the guard was restarted.
- [ ] Open: DP-2/DP-3 ScreenCast captures still black under GNOME (not investigated); `hdmi-preview`
  had failed (restarted); why `~/.config/freeshow/settings.json` bounds can be rewritten by a displaced
  window — FreeShow saves them on move/resize; a parked/hidden Primary (ATEM off) can corrupt them.

## Current State (2026-10-09 18:35 — is GNOME still intact? yes, plus one login-loop risk fixed)

- [x] Checked the GNOME path after the Sway work: GNOME exports `XDG_CURRENT_DESKTOP=ubuntu:GNOME`
  (confirmed from today's GNOME boots), exactly what `hdmi-preview` / `display-layout-guard` require;
  `start-ffmpeg-display.sh` only takes its Sway branch on `*sway*`; GNOME autostart entries unchanged
  (camera + livestream widgets; the new panels are Sway-only); installer `--check` in sync.
- [x] **Fixed a real risk:** Sway started `sway-session.target` (binds `graphical-session.target`) and
  nothing stopped it on exit. With lingering, logging out of Sway and into GNOME *without a reboot*
  would have hit the 2026-10-04 "graphical session already running" login loop. New
  `sway-session-run.sh` (Sway `exec`) imports the env, starts the target, waits for Sway's `shutdown`
  IPC event, then stops the target and unsets the Sway env. Tested on a throwaway headless Sway with
  a test target (active while running, inactive after exit). A one-off watcher was attached to the
  current live session too (it was started before the fix).

## Current State (2026-10-09 18:20 — Sway previews working; dashboard split into panels)

- [x] **Sway preview tiles:** `hdmi-preview-grim.service` had never started (condition expected
  `XDG_CURRENT_DESKTOP=sway`; Sway exports `sway:wlroots`). Fixed; DP-3 refreshes every 2 s. Dashboard
  accepts either capturer for DP-2/DP-3 and reports a stale grim frame as "DP-2 not connected (ATEM
  off?)" (grim refreshes continuously, so staleness = output gone). `tests/output-status-test.py` (5).
- [x] **Dashboard panels** (operator idea): Health panel under the camera widget (2512,796 460x620),
  Services panel under the livestream widget (2980,936 460x480); see `docs/sway-booth-plan.md`. Shared
  `js/service-state.js` extracted from `dashboard.js`; main dashboard re-checked (renders; schedule UI +
  PTZ UI tests pass). Screenshot-verified on DP-1. Not yet clicked by a human.
- [x] **All other cards converted too:** Schedule, Recording, Troubleshooting (+ service log viewer) and
  AI chat are panels tiled on DP-1's `panels` workspace (Super+3). Shared `schedule.js`, `recording.js`,
  `service-log.js` moved out of `dashboard.js` (verified nothing lost); schedule UI test repointed and
  passing. All four render live data (screenshot). Full dashboard still on `dash`.

## Current State (2026-10-09 18:05 — operator remote; first ATEM off/on under Sway)

- [x] **ATEM off/on under Sway (operator, ~17:21):** DP-1 unaffected (as designed: outputs keep fixed
  positions, the `primary` workspace parks hidden on DP-4 and the FreeShow Primary window stayed mapped
  — under GNOME FreeShow hid it). **Bug: both floating widgets were thrown off-screen** (x~9600/11300).
  Fixed by `sway-booth-guard.py` (i3ipc; on output changes / widget window events, settles 2 s and
  moves the widgets back to 2512,28 / 2980,28; single instance via a lock; `--once` for a manual fix).
  Started from the Sway config. Verified: a widget moved to 9000,500 by hand went back.
- [x] **Board + ATEM switched off at 17:21:45** (operator confirmed). `presonus-usb-watch` treated "card
  not present" as unhealthy: it kept restarting the bridge (and could escalate to a USB reset) into an
  absent device, and when the board came back it logged RECOVERED without noticing the bridge was down
  at its start limit — FOH would have stayed silent after power-on. Now: absent = wait quietly; present
  + bridge not running -> `reset-failed` + restart (debounced, hourly cap). Installed; it logs
  "PreSonus not on USB (board off?) — waiting". **Verify when the board is powered on** that the bridge
  comes back on its own (`journalctl --user -u presonus-usb-watch`).
- [ ] Not verifiable remotely: DP-2/DP-3/DP-4 content after the ATEM returns (screenshots via `grim -o
  DP-n` work under Sway and can be sent).

## Current State (2026-10-09 night — first live Sway session: layout fixed)

- [x] Operator logged into the Sway session (config from phase 2). Found: six apps tiled side by side
  (573 px each) with the floating widgets on top of the right ones; dashboard on `booth` instead of
  `dash`. Fixed live then in `audio-routing/sway/config`: `workspace_layout tabbed`, a 940 px right gap
  (via `exec_always swaymsg 'gaps right all set 940'` — config `gaps`/`workspace gaps` don't apply to
  existing workspaces on 1.11), dashboard rule by title, arrow-key focus/move + Super+W/E. Verified by
  clearing the gap and reloading from the file. Cheat sheet in `docs/sway-booth-plan.md`.
- [x] Health `session-guard` no longer flags `sway-session.target` (48/0/0).
- [x] **Tiled booth layout (operator request):** FreeShow 1500 px wide full height | right column
  1000 px: Claude terminal (700 tall) over Spotify; camera + livestream widgets keep their sizes in the
  940 px strip. `sway-booth-layout.sh` builds it (login + Super+Shift+L); browser -> `web`, extra
  terminal -> `term`, dashboard on `dash`. Startup now also opens a Claude Code terminal. Replaced the
  tabbed layout from earlier tonight. Next idea (operator's): split the web dashboard into individual
  panels in the free area under the widgets.
- [ ] Still to look at under Sway: dashboard preview tiles for DP-2/DP-3 (hdmi-preview is the Mutter
  ScreenCast path; grim backend from phase 2 not yet verified live), FreeShow Primary/Stage placement
  was correct, ATEM off/on behaviour, full reboot into Sway via autologin (still GNOME default).

## Current State (2026-10-09 late — USB swap: ATEM on the Renesas card, PreSonus on the motherboard)

- [x] **PreSonus on the Renesas card failed again on BIOS P10.62** (same xhci `0x11` / "Not enough bandwidth
  for altsetting 1" on every playback open; bridge restart-looped; link itself fine at 5.0 GT/s x1 — no
  BIOS/PCIe setting involved). Operator swapped the two devices (idea: the ATEM only needs 1080p MJPEG +
  stereo, much lighter than the 32SX's 64-ch audio).
- [x] **New topology (verified 16:21, health 48/0/0):** ATEM on the **Renesas card (bus 5)**, PreSonus
  **alone on the Matisse controller (bus 3, 09:00.3)**, chipset controller (02:00.0, buses 1/2) free.
  ATEM enumerated on bus 5 with no bandwidth errors; `ffmpeg-capture` re-attached by itself and the DP-4
  preview resumed; `presonus-foh-bridge` needed `reset-failed` (the earlier loop had tripped the start
  limit). The PreSonus now has a controller to itself, so the old shared-bus Audacity hang cannot recur.
- [ ] **Soak test still to do:** audio actually reaching FOH for a full service (Spotify/FreeShow ->
  Mixer -> bridge -> board), the ATEM stream for a Sunday stream, and a reboot (ports must keep the same
  controllers). If the ATEM misbehaves on the Renesas card later, the fallback is ATEM on the chipset
  controller (02:00.0) — try any other rear/front port until `lsusb -t` shows bus 1/2.

## Current State (2026-10-09 evening — BIOS P3.90 -> P10.62; Vivaldi keystore fixed for real)

- [x] **BIOS updated to P10.62** by the operator (was P3.90, 2019). After the reboot: health 48 pass /
  0 warn / 0 fail; PreSonus + ATEM present on USB. **Not yet checked (BIOS may have reset them):**
  auto power-on after power loss, boot order, memory speed, the Renesas card's PCIe settings. The RTC
  came up ~5 min behind and NTP stepped it at boot (journal timestamps jump) — probably the flash
  resetting CMOS; re-check the BIOS clock/timezone setting (RTC is UTC, Linux-side is fine).
- [x] **Real cause of "Vivaldi asks for a profile" + dashboard/browser failing the key check:** the two
  older profiles (main, dashboard) have `os_crypt: portal` in Local State = their key lives in the
  desktop secret portal (keyring item `com.vivaldi.Vivaldi`). `--password-store=basic` (which reached
  the live scripts only when I installed from the repo on Oct 8) makes Vivaldi use a different key, so
  its own keystore check says "changed ... profile unusable" and offers a profile picker — it was
  *not* the keyring lock. Fix: flag removed from `start-booth-browser.sh` and
  `start-booth-dashboard-view.sh` (widget profiles are new and keep it). Verified: relaunch shows no
  keystore errors; main browser restored its tabs. The blank keyring password is still right (no
  prompts at autologin).
- [x] The "internal error" dialog = apport report of the previous **shutdown** (FreeShow/Vivaldi/Spotify
  SIGTRAP when GDM tears the session down, report dated e.g. 16:02:03 = reboot). Harmless; dismiss with
  "Ignore future problems of this type" or root: `enabled=0` in /etc/default/apport.
- [x] `wait-for-network.sh` now uses `$SECONDS` (the 334 s it logged was a clock step, not a wait).

## Current State (2026-10-09 — first boot after the widgets/guard work; keyring + network ordering)

- [x] **Boot looked right:** after reboot with the ATEM already on, widgets, FreeShow outputs,
  program window and previews came up in place; CMP did not start (as intended).
- [x] **Network-dependent apps now wait for the internet:** `wait-for-network.sh` (polls
  NetworkManager `CONNECTIVITY=full`, 240 s cap, then starts anyway) wraps Spotify and the booth
  browser in their autostart entries. Measured this boot: link/`network-online.target` at 15:33:34,
  real internet (`CONNECTED_GLOBAL`) at 15:34:06. **GNOME 50 ignores `X-GNOME-Autostart-Delay`**
  (all autostart apps launched within the same second despite delays of 8/12/20) — the wrapper's
  `--delay` is the replacement if ordering is ever needed.
- [x] **Root cause of the password prompts + missing dashboard window:** autologin never unlocks the
  login keyring (`gkr-pam: couldn't unlock the login keyring`, every boot). Vivaldi's keystore
  check ("Encrypted keystore changed or is now unavailable ... Profile validation failed") ran at
  15:33:38 against the locked keyring for the **main and dashboard profiles** (the widget profiles,
  created later, are fine) — the dashboard window never appeared. Keyring items: Vivaldi/Chrome
  Safe Storage, gh token, an SMB password, Spotify portal key.
- [x] **Login keyring password set to empty (2026-10-09 ~16:00)** via GNOME's own change-password
  dialog (`audio-routing/scripts/keyring-blank-password.py` pops it; typed into the dialog, never
  seen by a script). Backup of the old encrypted keyring: `~/keyring-backup-20261009/`. Stored
  unencrypted now (0600, soundbooth only) — the usual autologin-kiosk trade-off. Affects: gh token,
  an SMB password (192.168.1.20), Vivaldi/Chrome Safe Storage key, Spotify's portal key.
  **Verify at the next reboot:** no password prompts, no Vivaldi profile picker, dashboard on ws 2.
- [x] The "Ubuntu has experienced an internal error ... spotify crashed with SIGTRAP" dialog is
  apport's report of the *previous* shutdown: FreeShow, Vivaldi and Spotify all SIGTRAP when the
  session ends (reports in /var/crash dated at each shutdown), shown by update-notifier at the
  next login. Not a live Spotify failure. Suppress with root: `enabled=0` in /etc/default/apport.

## Current State (2026-10-08 night — reboot-proof Claude sessions: built, awaiting opt-in)

- [x] `/handoff` command + SessionStart hook (`.claude/settings.json`, `.claude/hooks/handoff-context.sh`):
  a `HANDOFF.md` left by the previous session is injected into the next one, which archives it.
  Pipe-tested (silent without the file; valid JSON with it); fires from the next session start.
- [ ] `claude-remote.service` + `claude-remote-session.sh` (remote-control server in tmux, boot via
  lingering, survives logouts): **installed but disabled** — auto mode blocked starting an always-on
  auto-permission agent without operator sign-off. Needs `--spawn same-dir` (first-run prompt) and
  `systemctl --user enable --now claude-remote`. See `docs/claude-remote-continuity.md`.

## Current State (2026-10-08 night — Sway migration planned; headless prototype)

- [x] **Plan: `docs/sway-booth-plan.md`** — replace GNOME with Sway for declarative output/
  window placement (operator: volunteers don't care about the desktop). **Headless prototype
  passed** (Sway 1.11 unpacked to scratch, 4 virtual outputs): rules put Primary/Stage/Program
  fullscreen on their outputs; unplugging the DP-2 stand-in moved **nothing** else and hid the
  `primary` workspace; on replug it returned fullscreen automatically; `grim` per-output
  capture ~0.24 s. Untested: XWayland apps (FreeShow/ffplay), real hotplug.
- [ ] **Phase 0 needs the operator (sudo):** `apt install sway swaybg grim wayvnc
  xdg-desktop-portal-wlr python3-i3ipc wl-clipboard gir1.2-gtk4layershell-1.0`; Tailscale is
  installed but **logged out** (`NeedsLogin`) — `sudo tailscale set --operator=soundbooth` then
  `tailscale up`. sshd is up on the LAN (:22, password auth; `authorized_keys` empty).
- Note: this Claude session runs inside gnome-terminal — a GNOME logout (to try Sway) kills it.
  Run agents in tmux before the live trial.

## Current State (2026-10-08 late — housekeeping, widgets autostart, CMP manual, SYSTEM-STATE pass)

- [x] **Livestream + camera widgets autostart** (`audio-routing/autostart/soundbooth-widget-*.desktop`,
  delay 20 s). Livestream at DP-1's right edge (2980,28), camera to its left (2512,28); both
  undecorated and **sticky (all workspaces)** via new `widget-window-ctl.sh sticky|settle`
  (the reassert loop moved there from the livestream launcher). Camera launcher now X11 +
  positioned like the livestream one. Launched live and screenshot-verified.
- [x] **CMP removed from startup:** `camera-management(-watch)` disabled, dropped from
  `soundbooth.target` `Wants=`, installer `MUST_NOT_ENABLE`s them; health PASS when stopped
  (23/23 health unit tests). CMP is still running this session; it won't start next boot.
- [x] Drift fixed (`install-booth-autostart.sh`, `start-booth-browser.sh` installed from repo);
  `--check` in sync. Old `auto-move-windows-soundbooth-patch/` deleted from the repo.
  Dashboard deps pinned (`requirements.txt` + `requirements.lock`).
- [ ] **Left for the operator:** `rm -rf dashboard/backend/.venv.py312.bak` (74 MB, untracked;
  auto-mode refused an irreversible delete) and `sudo systemctl disable autorandr.service`
  (system unit, needs root; harmless as is).
- [x] **SYSTEM-STATE pass:** qpwgraph/CMP manual, widgets + capture tool documented, VLC-era
  limitations removed, autologin + workspace extension verified by the 17:17 boot.
  **WirePlumber 0.5.13 re-test** (silent pacat on a temp null sink): plain stream falls back to
  Mixer and stays there (unchanged, ffplay-audio-guard still needed); `node.dont-fallback=true`
  now **kills** the stream (0.4 ignored it). Still unverified on 0.5: restore-stream stale
  channelVolumes replay. Test left inert `zz_*` entries in WirePlumber's restore-stream state.

## Current State (2026-10-08 — PTZ widget tested on the real camera; preset buttons; stop race fixed)

- [x] **Real-camera test:** pan/tilt/zoom/Home confirmed working by the operator.
- [x] **Preset grid (operator request, 19:50):** the widget always shows **9 buttons, 3x3, for
  camera slots 1-9** -- the presets already stored on the camera; nothing to re-save. Unnamed
  = "Preset N" and still recalls (backend now allows recall of slots 1-9 without a name;
  other unnamed slots still refused). "Edit names": a name box per tile (Enter saves; empty =
  back to "Preset N"; never touches the camera) + a confirmed "Save view" per tile.
  **Verified slot mapping on the real camera:** VISCA recall 1/2/3 gave three distinct stored
  positions, and the camera's parked position equals preset 1 -> camera presets 1-9 = slots 1-9.
  Tests: grid cases added to `ptz-widget-ui-test.js` (19) and `ptz-visca-test.py`.
  Not yet seen on screen (operator was using the desktop remotely on the other workspace).
- [x] **Preset buttons (superseded by the grid above):** presets now show as big one-tap buttons; an **Edit** mode adds a
  button for a slot the camera *already* stores (`save_position=false`, camera untouched),
  renames inline, and keeps Update view / remove there, out of reach during service.
  Slot picker now includes slot 0.
- [x] **Bug (operator, high speed): release sometimes kept the camera moving.** A stop could
  overtake an in-flight drive (drive does a power inquiry first; requests run on a thread
  pool), so the drive landed after the stop and ran until the 1.5 s watchdog. Fixed both
  ends: `ptz.py` drops a drive that started before the latest stop (generation counter
  under a lock); the widget sends a second stop once any in-flight drive returns.
  New race cases in `backend/tests/ptz-visca-test.py`. **Needs operator re-test at high speed.**
- [x] **Stale pages after deploys:** static files had no Cache-Control, so Chromium cached
  heuristically and the relaunched widget kept the old HTML/JS. Static mount now sends
  `Cache-Control: no-cache` (ETag revalidation). Dashboard restarted.
- [x] **DP-1 goes low-res/"zoomed" when the ATEM is off** (operator report). DP-2 is the
  ATEM's HDMI input; ATEM off removes DP-2, and the old `monitors.xml` (only `.bak` left)
  stored that 3-screen set as a **1920x1080 mirror with DP-4 primary**. Wrote a new
  `~/.config/monitors.xml` from `replicability/provision/generate-monitors-xml.py` (all 8
  subsets incl. DP-1; 4-screen layout identical to live). **Takes effect at next login/reboot;
  then verify** by powering the ATEM off and checking DP-1 stays 3440x1440. Note: if anything
  persists a display change via GNOME Settings before that reboot, Mutter rewrites the file
  from memory and drops these entries -- just re-run the script. Hardware alternative if
  window shuffling still bothers: an HDMI EDID emulator between DP-2 and the ATEM keeps DP-2
  "connected" so nothing changes at all.
- [x] **ATEM unplug/replug left the outputs wrong** (operator test, 19:00). Found: every
  display reconfiguration (even re-applying an identical layout) makes Mutter move the
  fullscreen ffplay program window onto DP-1, and moves FreeShow's Primary output to DP-1
  (760,180); FreeShow also *hides* Primary when DP-2 vanishes and never re-shows it. On
  replug, capture recovery restarted ffplay while DP-4 was temporarily at x=5360, so it
  landed wrong too. Result: booth covered by program video, FOH TVs (via ATEM) showing the
  desktop/FreeShow UI. Recovered by hand (windowmap/move, restart ffmpeg-display).
- [x] **New `display-layout-guard.service`** (`audio-routing/scripts/display-layout-guard.py`,
  installed + enabled, `WantedBy=graphical-session.target`, `PartOf=` per convention).
  Event-driven on Mutter `MonitorsChanged` + 60 s sweep: (1) DP-1 layout as above, applied
  TEMPORARY; (2) program window not on DP-4 -> restart ffmpeg-display, DP-4 gone -> minimise;
  (3) FreeShow Primary/Stage hidden or misplaced while their screen is present and the
  output is `active` in FreeShow's settings -> map + move. Window actions need two sightings
  3 s apart and are rate-limited. `--check` prints verdicts, changes nothing. Tests:
  `audio-routing/tests/display-layout-guard-test.py` (25). **Verified live** by re-applying
  the layout: both displaced windows put back automatically within ~5 s. **Still to verify:**
  a real ATEM unplug/replug, and that turning an output off in FreeShow sets `active:false`
  (the guard relies on that to leave a deliberately-off output alone -- unverified).
- [x] **FreeShow main window was fullscreen on DP-2** after the replug (operator photo: FOH TV
  showing FreeShow's "New show" dialog). Moved back to DP-1 (120,100 1200x900, un-fullscreened);
  guard rule 4 added: main window anywhere but DP-1 -> un-fullscreen + put back (29 tests).
- [x] **`capture-screen.py CONNECTOR out.jpg [--width N]`** (`audio-routing/scripts`, in `~/bin`):
  one-shot screenshot of a whole monitor via Mutter ScreenCast (works for DP-1; X11 grabs
  can't see the desktop or Electron windows). Read-only.
- [ ] **ScreenCast of DP-2/DP-3 returns black since ~19:00** (fresh sessions too; dashboard tiles
  frozen at 19:00:14), while DP-1 captures fine and FreeShow's own preview shows live slides.
  Started with the ATEM replug + my temporary DP-2-primary test (Mutter now reports two
  primaries). Expect it to clear at next login; if not, investigate. Physical DP-2 output not
  confirmed either way at the time of writing.
- [x] **Real ATEM shutdown observed (20:06:24):** DP-2 dropped; DP-1 stayed 3440x1440,
  primary, 0,0 (screenshot confirmed, nothing zoomed); DP-3/DP-4 shifted left to 3440/5360;
  guard moved FreeShow Stage onto DP-3's new position within 3 s; FreeShow hid Primary (expected);
  ffmpeg-capture lost the ATEM and ffmpeg-display restarted aimed at DP-4's new spot, with no
  window until video returns. Mutter now reports only DP-1 as primary (the oddity below cleared).
  **Still unobserved: the ATEM coming back** -- expect DP-4 to move back to 7280 and the guard
  to restart ffplay onto it and re-show FreeShow Primary on DP-2. Check
  `journalctl --user -u display-layout-guard` after the next power-on.
- **Mutter oddity (my test):** after temporarily making DP-2 primary, Mutter keeps reporting
  DP-2 *and* DP-1 as primary through every later apply (incl. `gdctl set`); the shell behaves
  as if DP-1 is the only primary. Should clear at next login. The guard deliberately does not
  require a single primary (it would loop).
- **Note:** the monitor layout differs from the 2026-10-04 widget notes: DP-1 is
  3440x1440 at +0+0 (DP-2 +3440, DP-3 +5360, DP-4 +7280). Widget currently placed by
  hand at ~2985,131 (launched with `--ozone-platform=x11` so it can be moved); placement
  and autostart still undecided. Check SYSTEM-STATE's display section against this.

## Current State (2026-10-04 night — PTZ camera control widget built)

- [x] **PTZ control app with named presets** (`dashboard/backend/app/ptz.py`, `static/widget-camera.html`,
  `~/bin/start-widget-camera.sh`). VISCA over TCP :5678 direct to the PT12X (confirmed with read-only inquiries;
  the camera is in **standby**, which is why CMP's preview was waiting). Press-and-hold pad + zoom + home, named
  presets mapped to camera slots (`~/.config/soundbooth/ptz-presets.json`), saves confirm because they overwrite
  the camera's slot. Safety: resend-while-held, stop on release/blur/hidden, 1.5 s backend watchdog, refuses in
  standby. Tests: `tests/ptz-visca-test.py` (fake camera, 38 checks) and `tests/ptz-widget-ui-test.js` (13).
  Dashboard service restarted to serve it; live `/api/ptz/status` → standby, move correctly refused.
- [x] **AI chat widget + Subsplash window launchers** (same session): chat client extracted to
  `static/js/agent-chat.js` (shared; main dashboard chat confirmed still rendering), `widget-chat.html`,
  `start-widget-chat.sh`, `start-widget-subsplash.sh`. Chat needs `ANTHROPIC_API_KEY` (not set); Subsplash needs a
  one-time login at the booth. Not positioned/autostarted.
- [x] PreSonus disconnected at 18:09:53 because the operator switched the board off (not the instability). If FOH is silent after it is powered back on: `~/bin/presonus-recover.sh`, or `systemctl --user reset-failed presonus-foh-bridge && systemctl --user start presonus-foh-bridge` (the watcher is rate-limited to 10 restarts/hour).
- [ ] **Real-camera test needed** (someone at the booth, camera powered on): move/zoom/home, save + recall a
  preset, check the page looks right on DP-1. Not yet decided: where the widget sits (zones), whether to add
  preset recall to the AI chat tools.

## Current State (2026-10-04 evening — remote follow-ups after the 26.04 upgrade)

- [x] **FreeShow black outputs fixed.** `start-freeshow.sh` passed `--use-gl=desktop`, which Electron on
  26.04 rejects (`Requested GL implementation (gl=none,angle=none) not found in allowed implementations:
  [(gl=egl-angle,angle=default)]` — GPU process died in a loop). Flag removed (installed to `~/bin`).
  Separately, `~/.config/freeshow/settings.json` had Primary at x=2789 (landed on DP-1, the booth monitor)
  and Stage at y=1080 (hung off DP-3's bottom). Reset to Primary (3440,0) / Stage (5360,0); backup
  `settings.json.bak.20261004-prefix`. Verified window positions with `xwininfo`; **not verified on the
  physical TVs** (they were off) — put a slide live and look. Why the saved bounds were wrong is unknown
  (file predates the upgrade, 11:35). `~/.config/monitors.xml` is missing (only `.bak`/`~` copies).
- [x] **qpwgraph no longer starts at boot** (not on the FOH path; the ALSA bridge is). Removed from
  `soundbooth.target`, `ensure-audio-routes.service` and the installer's enable list; now an
  `OPTIONAL_SERVICES` entry in health. Manual: `systemctl --user start qpwgraph`. Backup of the old units:
  `~/systemd-user-backup-20261004-qpw`.
- [x] **Health guard `session-guard`**: FAILs if any user unit `Wants=/Requires=/BindsTo=/Upholds=`
  `graphical-session.target` (the 26.04 login-loop cause).
- [x] **PreSonus: the Renesas uPD720201 PCIe card (06:00.0) is the fault.** On it, opening playback fails
  every time (`xhci-pci-renesas: unexpected command completion code 0x11` → `usb 5-1: Not enough
  bandwidth for altsetting 1`, bridge restart-loops); same errors on the 24.04 boots, so not the upgrade;
  a new cable changed nothing. On a motherboard port (bus 3, Matisse, shared with the ATEM) it enumerates
  clean and `presonus-foh-bridge` runs. **Audio end-to-end not verified** (nothing playing). The card's firmware is fine:
  `setpci -s 06:00.0 6c.l` = `00202609` → FW **2.0.2.6** (latest) loaded from its own ROM, so the
  `failed to load firmware renesas_usb_fw.mem, fallback to ROM` line is benign — no file needed. Cause of the
  `0x11` (xHCI "Parameter Error" on Configure Endpoint) is **unknown**; suspect this controller can't schedule
  the board's 64-ch high-bandwidth iso endpoints (unproven). Leave the board off this card.
  Bus 3 shares bandwidth with the ATEM (see the Audacity note) — a chipset-controller port (`02:00.0`,
  buses 1/2) is the preferred long-term home.
- [x] **Spotify: snap replaced by the apt `spotify-client`.** The snap's AppArmor blocked FreeShow's MPRIS
  polling (logged every second). Spotify rotated its repo key; upgrade left `spotify.sources` pointing at a
  0-byte key. Autostart now `/usr/bin/spotify`. Snap login data (`~/snap/spotify`) may still exist.
- [x] **Autologin restored** (operator ran the `sed` with sudo; backup `/etc/gdm3/custom.conf.bak-20261004`). Needs a real boot to verify: `journalctl -b -g 'already running'` should be empty and the session should start without the greeter.
- [ ] Still open: `camera-management` `:9999`, PreSonus audio end-to-end, TVs
  check of FreeShow, dashboard AI chat, stale WirePlumber 0.4 / GNOME 46 claims, autorandr cosmetic.

## RESUME HERE (handoff written 2026-10-04 ~14:50 CDT, before moving to a remote session)

Context: the 24.04 → 26.04 upgrade earlier today broke GDM login and several booth pieces. Read
`docs/ubuntu-26.04-upgrade-login-incident.md` (timeline, root cause, evidence) and SYSTEM-STATE.md's
"Ubuntu 26.04 upgrade" section first. Everything below was done and committed (`45fc39f`, `9b71208`,
`a6c7936`); working tree is clean except two intentionally-untracked items.

**Done + verified live:** login loop fixed (five units `PartOf=` not `Wants/Requires=`; clean login on
the next boot) · dashboard venv rebuilt on Python 3.14 (service up, HTTP 200) · WirePlumber Lua rules
ported to 0.5 `.conf` (ATEM rule verified after a live restart) · GNOME user extensions re-enabled.

**Open, in suggested order:**
1. **Reboot-verify** (operator was going to reboot): dashboard window lands on workspace 2;
   `soundbooth-multiview-workspace` extension no longer OUT OF DATE (`gnome-extensions info`); no
   `journalctl -b -g 'already running'`; ATEM card absent from `pactl list cards`; `ffmpeg-capture` up.
2. **Autologin is off** — `/etc/gdm3/custom.conf` has `AutomaticLoginEnable`/`AutomaticLogin=soundbooth`
   commented out (done 14:13 today during troubleshooting; not by an agent). Booth waits at the greeter
   after boot. Restoring needs root (operator's call). Safe to restore now the login loop is fixed;
   expect `gkr-pam: couldn't unlock the login keyring` under autologin (also happened on 24.04).
3. **PreSonus 32SX is not on USB** (`lsusb` empty; health FAIL; `presonus-foh-bridge` restart-loops,
   `presonus-usb-watch` says power-cycle) — power/cable, looks unrelated to the upgrade. Once it is back:
   confirm the PreSonus soft-mixer WirePlumber rule applies (`51-presonus-soft-mixer.conf`, never tested)
   and that FOH audio works (`~/bin/soundbooth-health.sh`, then `ensure-audio-routes.sh`).
4. **CMP preview:** `camera-management.service` is active but nothing listens on `:9999`
   (health WARN). Not investigated; `camera-management-watch` is supposed to recover it. Check whether
   it's upgrade-related (Electron/AppImage under GNOME 50, DISPLAY=:0 / Xwayland).
5. **Dashboard AI chat** untested after the venv rebuild (anthropic SDK jumped 1.4 → 1.11). Consider
   pinning `dashboard/backend/requirements.txt`.
6. **Stale 0.4-era claims** in SYSTEM-STATE.md (WirePlumber 0.4.17 behaviours — ffplay fallback to Mixer,
   `restore-stream`, `node.dont-fallback`; GNOME 46 extension-reload notes) are unverified on WP 0.5 /
   GNOME 50. Re-verify and correct as encountered. `ffplay-audio-guard` logged a failed park attempt
   during the WirePlumber restart — worth a look when the room is quiet.
7. **Cosmetic/cleanup:** `autorandr.service` failed (no profiles; disable or ignore); empty GNOME
   wallpaper URI; drop `tiling-assistant` per the cockpit plan (both tiling extensions are enabled, as
   before the upgrade); delete `dashboard/backend/.venv.py312.bak/` (74 MB, untracked) when satisfied;
   delete the obsolete `audio-routing/gnome-shell-extensions/auto-move-windows-soundbooth-patch/`
   (targets the retired Multiview; do not reapply).

**Known drift, not from today's work:** `install-soundbooth-system.sh --check` reports
`~/bin/install-booth-autostart.sh`, `start-booth-browser.sh`, `start-booth-dashboard-view.sh` differ
from the repo (looks like in-progress DP-1 widget work from earlier today). Resolve deliberately.

**Cautions for the next session:** don't restart `wireplumber` mid-service (ffplay audio can fall onto
Mixer/FOH). Nothing may `Wants=/Requires=/BindsTo=/Upholds=` `graphical-session.target` in a user unit.
Backups of today's edits: `~/systemd-user-backup-20261004-142803`,
`~/wireplumber-lua-retired-20261004/`.

## Current State (2026-10-04 — GNOME login blocked by user units starting graphical-session.target)

- [x] **Bug:** GNOME refused login ("A graphical session is already running!") because
  `Wants=`/`Requires=graphical-session.target` in five user units started the target before GNOME.
  Replaced with `PartOf=` in `ardour`, `qpwgraph`, `soundbooth-dashboard`, `hdmi-preview`,
  `camera-management`; `qpwgraph` `WantedBy=default.target` → `graphical-session.target`
  (`reenable`d). Repo copies in `audio-routing/systemd/` and `dashboard/systemd/` updated to match;
  convention recorded in SYSTEM-STATE.md. `verify` clean, no cycle warnings, nothing restarted.
  Backup: `~/systemd-user-backup-20261004-142803`.
- [x] **Verified by a real boot (14:33):** login succeeds, no "already running", no ordering-cycle
  warnings. Mechanism and timeline: `docs/ubuntu-26.04-upgrade-login-incident.md` (this was the
  24.04 → 26.04 upgrade made at 13:32–13:55 the same day; SYSTEM-STATE.md has a new
  "Ubuntu 26.04 upgrade" section listing what is now stale).
- [ ] **Post-upgrade problems found in the logs, NOT fixed** (details in the incident doc):
  1. ~~`soundbooth-dashboard` down~~ — **FIXED 14:39**: venv rebuilt on Python 3.14, service up,
     HTTP 200. Old venv at `dashboard/backend/.venv.py312.bak`. Agent chat (anthropic SDK
     1.4→1.11) not exercised.
  2. ~~WirePlumber 0.5 ignores the Lua rules~~ — **PORTED 2026-10-04** to
     `audio-routing/wireplumber/5{1,2}-*.conf` (live in `~/.config/wireplumber/wireplumber.conf.d/`,
     installer deploys them). **ATEM rule verified live** (WirePlumber restarted 14:42:
     `pactl list cards | grep -i extreme` now empty, capture unaffected, ffplay stayed on HDMI).
     PreSonus rule still unverified — needs the board on USB. Old Lua in `~/wireplumber-lua-retired-20261004/`.
  3. ~~GNOME user extensions disabled~~ — **FIXED 14:45**: `disable-user-extensions` → false,
     tilingshell + auto-move-windows ACTIVE. `soundbooth-multiview-workspace` metadata/`ws.index`
     fixed in repo + deployed but reads OUT OF DATE until the **next login** (shell caches
     metadata); verify the dashboard lands on workspace 2 after the next reboot.
  4. Autologin commented out of `/etc/gdm3/custom.conf` at 14:13 (operator troubleshooting);
     decide whether to restore. Needs root.
  5. PreSonus not on USB; `presonus-foh-bridge` restart-looping (power, not the upgrade).
  6. Cosmetic: `autorandr.service` start-limit-hit, empty wallpaper URI, assorted vendor noise.

## Current State (2026-10-04 even later — undecorated widget was landing under the top panel; fixed)

- [x] **Bug, caught live by the operator right after the decoration work
  above shipped:** the undecorated widget's top edge landed under/behind
  GNOME's top status bar on DP-1. Two separate problems, both fixed in
  `start-widget-livestream.sh` / `widget-window-ctl.sh`:
  1. **No panel clearance in the position math.** The script positioned
     using raw monitor Y (`POS_Y=$Y`, i.e. DP-1's own top edge, 1080) with
     no margin for the bar. `_NET_WORKAREA` can't be used to compute this on
     this box — it reports the full virtual desktop with nothing reserved
     (`0,0,7280,2520`), apparently because the bar is Shell/Wayland-native
     UI, not an X11 panel with strut hints, so Mutter never publishes a
     reduced workarea for XWayland clients to read. Fixed empirically
     instead: other DP-1 windows placed by Mutter's own (decorated) default
     placement — FreeShow, Spotify — land with their frame-top at
     monitor-Y + 28px. Added `TOP_PANEL_MARGIN` (default 28, override via
     `SOUNDBOOTH_WIDGET_TOP_MARGIN`) and apply it to `POS_Y`. If the booth's
     panel height/theme ever changes, re-derive this from a
     currently-correctly-placed window's Y, not by guessing.
  2. **Mutter re-decorated the window *after* the first successful
     undecorate**, during Chromium's own startup settling (GPU/vsync errors
     were logging around the same time) — confirmed live, not theoretical:
     watched it happen on a cold launch. No confirmed root cause (which
     internal Chromium map/configure event triggers Mutter to re-evaluate
     decoration isn't nailed down), so rather than chase it,
     `undecorate_when_ready()` now **keeps reasserting** undecorate+move for
     ~8s after the first success instead of trusting a single good read —
     same philosophy as `vlc-display-lib.sh`'s same-value-twice debounce for
     the DP-4 boot race elsewhere in this codebase. Watched a full cold
     launch catch and correct a real re-decoration mid-sequence, then stay
     clean 15s+ past the end of the reassertion window.
  - **New `move` action on `widget-window-ctl.sh`** (`CLASS move X Y`,
    absolute root coords via `xdotool windowmove --sync`) to support the
    reassertion above; also usable standalone for manual repositioning.
  - Verified visually at every step using the booth's own screenshot method
    — and specifically **screenshotted the outer frame window, not the
    inner client**, after catching myself making the same mistake once
    already this session (`import -window` on the client ID always shows
    clean content regardless of whether Mutter has it wrapped in a frame —
    it only proves the page itself renders, not that the frame is actually
    gone on screen).
  - **Unrelated housekeeping note found while fixing this:** `pkill -f
    "<pattern>"` self-matched the wrapping shell invocation **twice** more
    this session (the pattern text is also literally present in the
    submitted command's own argv) — confirms this isn't a one-off, it's a
    real recurring footgun for this kind of live-system work. Prefer
    killing a captured exact PID over `pkill -f` whenever the pattern might
    also appear in the current command's own text.

## Current State (2026-10-04 later — widget decorations stripped; reusable window-control script)

- [x] **`start-widget-livestream.sh` now launches undecorated** — no
  titlebar, no minimize/maximize/close buttons — so it reads as a fixed
  cockpit panel rather than a browser window. Two changes made together:
  1. Added `--ozone-platform=x11` to the Vivaldi launch (was native Wayland).
     Needed because X11 tools (`xdotool`/`xprop`) cannot see or manipulate a
     native-Wayland Vivaldi window at all — confirms/extends
     [[booth_gui_screenshot_method]] beyond "for screenshotting only": this
     is now how the widget runs permanently, not just a one-off capture
     trick. Same XWayland path several other booth apps (FreeShow, Camera
     Management Platform, Spotify) already use per earlier `wmctrl` output,
     so this isn't a new pattern for the machine.
  2. On launch, a backgrounded poll (`undecorate_when_ready()` in the
     script) waits for the window then calls the new
     **`widget-window-ctl.sh`** to strip it via a live `_MOTIF_WM_HINTS`
     property change. **Confirmed Mutter honors this live, no relaunch
     needed** — toggling `decorations=0`/`1` on the already-mapped window
     immediately drops/restores its `mutter-x11-frames` wrapper. Verified
     round-trip (undecorate → decorate → undecorate) on the real running
     widget without disturbing it.
- [x] **New `audio-routing/scripts/widget-window-ctl.sh`** (installed to
  `~/bin`) — generic by WM_CLASS (defaults to `SoundboothWidgetLivestream`):
  `status` / `decorate` / `undecorate` / `close`. This is the safety valve
  the operator asked for, since an undecorated window has no clickable
  close button: `widget-window-ctl.sh SoundboothWidgetLivestream decorate`
  gets the titlebar (and with it drag/resize/close-by-click) back by hand at
  any time; `... close` closes it outright. Operator's stated direction:
  fine with no close button long-term (`/thinking` toward a future custom
  tile manager that fills the screen with fixed panels, no open/close/drag
  needed), but wanted *some* recovery path — this is it.
- [x] **Found and fixed a real bug while building this:** `xdotool search
  --class "$CLASS" | head -1` is not reliable — Vivaldi/Chromium creates a
  second, hidden **10x10 helper window carrying the same `--class` string**
  as the real content window (name `vivaldi-stable`, instance
  `vivaldi-stable`; the real one's instance is the page URL). Matching by
  class alone and taking the first result silently grabbed the helper once
  and no-op'd on the actual window (titlebar stayed). Fixed by picking the
  **largest-area** match among same-class windows instead of the first —
  robust regardless of title text, which the widget's own `<title>` controls
  and could change independently.
- [x] **Verified visually, not just structurally** — screenshotted the real
  production widget (not a throwaway copy) before and after, via the
  established `--ozone-platform=x11` + `import -window` method: titlebar
  fully gone, content starts flush at the top edge, DP-2 tile still showing
  live real content throughout. Confirmed the live widget's browser process
  stayed healthy through the whole decorate/undecorate round-trip.
- **Minor, not yet addressed:** each decorate/undecorate toggle nudges the
  window's position/size slightly (Chromium re-lays-out its content bounds
  when the frame appears/disappears — observed drift was a few tens of
  pixels, not large). Not corrected automatically; if `widget-window-ctl.sh
  decorate` gets used for real troubleshooting, expect to reposition
  afterward rather than assuming it snaps back exactly.
- **Earlier in this same session:** also did the deferred first real
  launch-and-eyeball pass (see entry below) and found/worked around a
  stability issue where a parallel throwaway verification browser killed the
  real widget's process (cause not confirmed — leading suspects a `pkill -f`
  pattern self-match or GPU contention). That risk is unchanged by today's
  decoration work; still avoid running a second Vivaldi verification
  instance at the same time as the real widget.

## Current State (2026-10-04 — livestream widget launched and eyeballed for the first time)

- [x] **Launched `~/bin/start-widget-livestream.sh` live on DP-1** (positioned
  top-right of the ultrawide, 4900,1080 / 460x900 per the script's placeholder
  geometry) — confirmed with the operator first that no service was in
  progress (Sunday, late morning) before doing it, per the prior session's
  deferral note below.
- [x] **Visually verified via a throwaway `--ozone-platform=x11` capture**
  (same method as [[booth_gui_screenshot_method]]): title bar reads
  "Livestream", status correctly shows **"Off air / Not streaming"** with a
  **Start Livestream** button, and the DP-outputs tiles render — **DP-2
  (FreeShow Primary) showed real, current lyrics text**, confirming the
  preview pipeline behind the widget is genuinely live, not stale/placeholder.
  DP-4/LIVESTREAM tiles were black, consistent with no program feed /
  relay-off at the time. DP-3 wasn't scrolled into view this pass.
- [x] **Deliberately did not click Start/Stop** — that control hits the real
  `/api/services/.../start` endpoint regardless of which browser window
  triggers it, so exercising it from a throwaway verification instance would
  have started the actual broadcast to Subsplash. Confirm-modal / real
  start-stop behavior is still **not yet exercised**.
- [x] **Found and worked around a reproducible-once stability issue:**
  running the throwaway X11 verification browser *alongside* the real widget
  killed the real widget's browser process with no crash report and no OOM
  in `dmesg` — cause not confirmed. Leading suspects, neither confirmed:
  (a) a `pkill -f "user-data-dir=/tmp/..."` cleanup command matching more
  than the throwaway instance (the pattern text was also present in the
  wrapping shell invocation's own command line — a pkill/pgrep self-match
  footgun worth remembering for future cleanup commands: prefer killing a
  captured exact PID over `pkill -f` with a pattern that may also appear in
  the current command's own argv); (b) GPU/compositor resource contention
  between two simultaneous Vivaldi instances on this machine's single WX3200
  (same class of fragility as CMP's documented GPU-process crashes). Worked
  around by not running a verification instance and the real widget at the
  same time going forward. Relaunched the real widget afterward; confirmed
  stable on its own.
- [ ] **Still not done:** disable `tiling-assistant`, real Start/Stop +
  confirm-modal click-through, DP-3 tile visual check, decide autostart
  wiring once zone geometry is picked.


### 2026-12-06 — FreeShow drop folder
- Drag-and-drop *into* FreeShow doesn't work here (sway/Electron). New: drop files in **`~/Documents/To-FreeShow`** →
  `freeshow-import.path/.service` (user units, enabled) run `~/bin/freeshow-import.sh`, which moves mp4 → FreeShow
  Videos, images → Pictures (`~/Documents/FreeShow/Media/*`, the FreeShow media folders); webm/mkv/mov/avi are converted first.
  Tested with an mp4. Not yet in volunteer docs / SYSTEM-STATE helpers list.

### 2026-12-13 — service-morning issues (to look at after service)
- **ATEM auto-record did not take at first:** follower sent start at 09:23:09 via 172.27.13.169 (USB network);
  at 09:24:09 "2 start attempts without a recording -> reconnecting", reconnected via 192.168.2.252; operator also
  pressed Start Recording. Recording confirmed ("Service 2026-12-13", T9). Check why the USB-network path didn't start it.
- **Board USB capture refused again** (`usb_set_interface failed (-71)`, same as 2026-11-22): stream-audio recording
  failed 4x from 09:23. No board audio today; mix analysis to be done from the ATEM recording instead.

- **Board power-cycled 09:26 (operator) fixed the -71 refusal**; recording resumed 09:27 (`stream-audio-2026-12-13_0927.flac`).
- **Per-channel board recording (operator decision 2026-12-13):** channels 1-24 except 21 (21/25/26 = PC audio), one mono
  FLAC each under `~/Recordings/stream-audio/channels/<stream file name>/chNN.flac`, kept **28 days**; the stream FLAC is kept
  forever. Same 64-ch capture as the stream mix (no extra USB load). Built + tests pass in the repo
  (`audio-routing/scripts/stream-audio-record.sh`, `audio-routing/tests/stream-audio-record-test.sh`); **Installed to ~/bin
  2026-12-13 10:33** after the stream ended (atomic replace); first real run = next stream. Env: `STREAM_AUDIO_CHANNELS`,
  `STREAM_AUDIO_CHANNEL_KEEP_DAYS`.
## Older history
Sections before 2026-10 (July–September 2026) are in **`docs/status-archive-2026.md`** (moved 2026-11-08 to keep this file small for every session).
