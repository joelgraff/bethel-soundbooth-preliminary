# Sound booth and A/V upgrades — roadmap

Compiled 2026-10-11 from the project's records (`STATUS.md`, `SYSTEM-STATE.md`, `docs/*`) and from
what the operator has said in sessions. **Provenance is marked:** **[you]** = raised or asked for by
the operator; **[found]** = turned up during the work and flagged, not yet requested. Nothing here
is a purchase decision unless it says so.

## A. Hardware / equipment upgrades under consideration

| # | Upgrade | Why | Status / blocker | Rough cost |
|---|---|---|---|---|
| A1 | **Replace the GoFanco HDMI-over-Cat extenders** with real HDBaseT units, or an active fiber HDMI cable for the short pulpit/stage run **[you]** | 2020 units, the known weak point; the stage monitor (DP-3) went black on 2026-09-27 and the back-TV run is ~200 ft | Two directions not yet chosen. **Blocked on measuring the DP-3 (pulpit) cable run**; only the DP-4 run (~200 ft) is documented | extender kits: low hundreds each (verify); fiber cable: tens to ~$150 (verify) |
| A2 | **Review the video switcher** (ATEM Mini Extreme) **[you]** | You dislike the text-macro overlay/scene workflow and the ATEM's own streaming/networking; our livestream already bypasses its encoder | No decision. Options explored: **H2R Layouts** (free visual SuperSource/macro builder, runs on the MacBook), Roland V-80HD/V-160HD (front-panel scenes, ASCII control), ATEM Television Studio HD8. **Next step if pursued: try H2R Layouts against the current ATEM first** | $0 (H2R) to ~$1.5–3k+ (hardware; verify) |
| A3 | **UPS for the booth equipment** **[you]**, **building-wide power backup** **[you]** | Outage on 2026-10-11 cut the ATEM recording and corrupted the PC's filesystem | Plans written: `docs/ups-plan.md`, `docs/church-power-backup-plan.md`. Needs wattages and a load study | UPS ~$150–$600; generator/battery $3.5k–$35k+ (residential ranges) |
| A4 | **Put the PreSonus on the chipset USB controller (buses 1/2)** **[found]** | Today: PreSonus alone on the Matisse controller, ATEM on the Renesas PCIe card (which cannot carry the PreSonus's 64-ch audio). Bus numbers can reshuffle after cable moves | Working now. `usb-port-map.sh` exists to record which physical port is which controller; never run | $0 |
| A5 | **Larger or cleaner root disk** **[found]** | `/` is 46 GB and was 98% full (83% after cleanup); snaps use ~5 GB | Space freed; needs root to cap the journal (`SystemMaxUse`) and remove old snaps | $0 (or a bigger SSD) |
| A6 | **GPU: no VP9 hardware decode (Radeon Pro WX 3200)** **[found]** | webm/VP9 media stutters in FreeShow; convert to MP4/H.264 instead | Known limitation, not a request | a newer card, if ever needed |
| A7 | **Other cameras** **[found]** | Docs list only the one PT12X; the ATEM multiview shows a "Camera 3" input | Unknown what, if anything, is connected; verify | — |
| A8 | **Shared TVs: cast to any combination of TVs without the booth** **[you]** | Guest speakers / Bible study teachers presenting from a laptop (also files/links) to one or more TVs, incl. a conference room TV | Plan: `docs/planning/shared-tv-casting-plan.md`: HTTPS web login + browser screen share to a dedicated media server, which forwards to one identical receiver per TV (CEC input switching). Phase 0 checks first | pilot ~$400–700 new, much less with donated Pi 5s; all 7 TVs + server = 8 Pis (verify) |
| A9 | **Rack-mount 32SX-class mixer on stage right as the stage I/O** **[you]** (2026-11-18) | Replaces the two NSB 16.8 stageboxes and maybe the two SW5E AVB switches; all stage cables run to stage right; fewer devices and failure points | Idea; not decided. More mixer than needed at that position. Retired stageboxes: sell, keep as backup, or reuse at a camp chapel. See `docs/steward/cable-management.md` | ~$1,200 (operator's figure) |

## B. Firmware and maintenance

| # | Item | Status |
|---|---|---|
| B1 | **Computer BIOS** **[you]** | Done 2026-10-09: P3.90 → P10.62. Still to check by eye: "restore on AC power loss", boot order, memory speed. |
| B2 | **Camera firmware** (PT12X **[found]**) | Camera is on SOC v6.2.82; PTZOptics' own app lists v6.3.62. Do not flash mid-service; no plan to. |
| B3 | **ATEM firmware** (2.31) **[found]** | Updated only from the MacBook's ATEM Setup; not looked at. |
| B4 | **MacBook documented as the maintenance workstation** **[you]** | Role/boundary write-up drafted, not merged into `SYSTEM-STATE.md`; model/year not recorded. ATEM-backup test with `openswitcher` (no Mac needed) not tried. |
| B5 | **PreSonus mixer channel map** **[you]** | In progress: needs a photo of channels 17–24, and verification that ch 26 is blank and ch 2 and 4 are both "Ac Gtar". Goes in `docs/mixer-channel-map.md` (not created yet). |
| B6 | **Back up `~/.config/soundbooth` (stream keys, tokens)** **[found]** | Not in git; needs an encrypted copy. NAS exists; see `docs/church-backup-plan.md`. |

## C. Software / workflow

| # | Item | Status |
|---|---|---|
| C1 | **Move the booth desktop from GNOME to Sway** **[you]** | Built and run live (tiled layout, 6 dashboard panels, guards). Not the default login. To do: pick Sway at login for a weekday trial, then `Session=sway` autologin (needs root), and re-verify ATEM off/on end to end. See `docs/sway-booth-plan.md`. |
| C2 | **Real docked panels (layer-shell) and VNC desktop on a virtual output** **[you]** | Phase B of the Sway plan; needs `gtk4-layer-shell` and `wayvnc`. |
| C3 | **Remote access that survives a reboot** **[you]** | Tailscale is up (SSH on); `claude-remote.service` connected. Needs the operator's client confirmed, and an SSH key or Tailscale SSH policy. |
| C4 | **Subsplash confirmation panel** **[you]** | Launcher built (`start-widget-subsplash.sh`); needs a one-time login at the booth, then placement. |
| C5 | **Dashboard AI chat** **[you]** | Built; needs an Anthropic API key in `~/.config/soundbooth/dashboard.conf`. |
| C6 | **Livestream: test the new encode through Subsplash** **[you]** | Split encode (High@4.0, 4 Mbit/s CBR, 30 fps) is live locally; not yet seen through Subsplash. Needs a short test event. |
| C7 | **Livestream audio quality** **[you]** | "Has always suffered." You deferred it. Likely candidates: mix to the ATEM, loudness, clock-drift correction. Needs a description of what is wrong. |
| C8 | **A/V lip-sync check at 30 fps; livestream-vs-overflow-TV delay** **[found]** | The 0.25 s delay was tuned at 24 fps; `FFMPEG_TV_EXTRA_AUDIO_DELAY_SEC` exists for the TV leg. |
| C9 | **Stop the stream from the ATEM's physical button** **[you]** | Deferred long ago; command-line/dashboard control shipped instead. |
| C10 | **Camera control: preset recall in the AI chat; zone placement decided** **[you]** | Presets 1–9 work; chat integration undecided. |
| C11 | **GNOME `tiling-assistant` removal** **[you]** | Moot if Sway becomes the default. |
| C12 | **Volunteer-facing portal / wiki** **[you]** | Exists locally (`portal/`); content to keep aligned with SYSTEM-STATE. |

## D. Recently completed (for context)

BIOS update; keyring and Vivaldi prompt fixes; network-wait for Spotify/browser; display guard and
Sway widget guard; dashboard split into 6 panels; ATEM auto-record that follows the stream; split
encode (TV leg + Subsplash-profile stream); 1080p30; overflow-TV audio level; faster output tiles;
camera presets 1–9; power outage handling; UPS, power and data-backup plans.

## E. Suggested order (my suggestion, not a decision)

1. UPS on the booth PC/ATEM + the BIOS power-loss setting (A3, B1) — cheapest, prevents a repeat.
2. Subsplash test event for the new encode (C6) — nothing else is verified until it has run.
3. Measure the pulpit run (A1) and the room's loads (A3) — both are the blockers for the big items.
4. Weekday trial of Sway (C1), then decide the default.
5. Back up the secrets (B6), mixer channel map (B5), MacBook write-up (B4).
6. Switcher evaluation with H2R Layouts (A2), only if the overlay workflow is still a pain.
