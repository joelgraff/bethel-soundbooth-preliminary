# Soundbooth Project — Cross-Session Status

Updated: 2026-12-17 (livestream one-time start now survives shutdown; Christmas Eve start moved over); previously 2026-11-22 late (ch 21 verified at the board + trim set, 32SX fully mapped in `docs/mixer-channel-map.yaml`, architecture-docs design + signal-chain reconciled, PipeWire packages held); previously 2026-11-22 (ch 21 speech cancellation found + fixed in repo; board recorder failure); previously 2026-11-15 (camera widget centred after boot; continuity-plan doc gaps); previously 2026-11-08 (system analysis follow-through; earlier: capture audio wedge + xrun check); previously 2026-10-25 (operator clarifications); previously 2026-10-18 (cockpit/stream/PTZ session; see the 2026-10-18 section). Previously: 2026-10-04 night (remote follow-ups; see first section). Earlier: (handoff to remote session; graphical-session.target unit fix; widget's undecorated-launch position fixed: was landing under GNOME's top bar)


## Open items (current; keep this list short and true)

- [x] **Scheduled start no longer waits for the camera (operator, 2026-12-22; INSTALLED 05:50, 26/26 suites).** `livestream-autostart.sh` starts the stream
      at once (weekly and one-time); the 20-min wait, its settings and its "camera never answered" alert are gone. Without
      camera video you get "Camera lost - stream still live" ~2 min in; after 2 h live that still ends the stream (unchanged).
      New test `livestream-autostart-test.sh`. First real run OK: Thu 2026-12-24 16:56 (one-time), live until 17:49; Sun 12-27 weekly start
      also ran (relay up 1 h 28 min, stopped 10:51). **Left:** the intro video
      (`docs/video/`) still says "as soon as the camera answers"; fix at the next re-render.
- [ ] **Camera wake / standby over the network (operator, 2026-12-22; INSTALLED 06:10, 27/27 suites, wake + standby run on the real camera).** Widget button **Wake camera** / **Standby**,
      `camera-power.py on|standby|status`, automatic wake from 25 min before every scheduled start, and the "Ready" alert now
      reads the camera's power state (it only pinged, so standby looked fine). Details: SYSTEM-STATE "Power over the network".
      **Checked 12-24 and 12-27:** the journal says "camera is on" (16:35 / 09:00) and the alert was sent (16:40 / 09:10); its
      wording isn't logged, so "✓ Camera on" on the phone is still to confirm. An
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
      try `SDL_VIDEO_ALLOW_SCREENSAVER=1`; no back-off on `ffmpeg-capture`); backups:
      **2026-12-27** `backup-configs.sh` now covers `~/.config/{soundbooth,sway,waybar,freeshow}` + FreeShow's shows/config, private
      file mode, no partial `.git`; new 15 MB archive, test restore OK. Weekly NAS copy added the same day: see SYSTEM-STATE
      "Config backup"; run by hand through the service OK (11:04, checksum verified); first timer run today 14:00. Stale below: `companion`/`testuser` accounts are gone; health finds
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

## Older history

Sections dated **2026-11-18 and earlier** (July–November 2026) are in **`docs/status-archive-2026.md`** (September and before moved 2026-11-08; October to 2026-11-18 moved 2026-12-23 to keep this file small for every session). Unchecked boxes in them were reviewed on 2026-12-23 and are stale (Sway is installed, the disk is at 59%, `.venv.py312.bak` is gone); anything still real is in "Open items" above.
