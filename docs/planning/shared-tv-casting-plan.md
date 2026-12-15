# Shared TVs: cast to any TVs from any source, without the booth

Status: **idea / planning** (started 2026-11-15). Nothing bought or installed. Prices are rough; verify.
History (all 2026-11-15): HDMI-over-IP on the Cat runs → rejected (runs are GoFanco-only) →
Pi per TV → TVs' own Chromecast (operator wanted no extra boxes) → **back to a Pi per TV with a
dedicated server**, accepted by the operator *as long as every receiver is deployed identically*.
The TV-only design is kept below as the fallback.

Media room (2026-12-15): the kiosk is built with casting plumbed in but not built: a receiver page on the
room TV, a display-control API and a reserved `media-room/cast/` service. See `media-room/docs/kiosk-plan.md`,
"Casting: plumbed, not built".

## Goal (operator's words)

> Be able to cast to one or any number of TVs from any source without the soundbooth.
> A local SSL web login to access them, then screencast to the selected TVs.

**Who uses it:** guest speakers and Bible study teachers. Non-technical people, often once.
No booth operator and no app install.

**Sources wanted:** laptop (wireless), USB stick, DVD, web.

## TVs

| Zone | TVs | Fed today by |
|---|---|---|
| Sanctuary FOH | 2× 85" Sony Bravia | DP-2 (FreeShow Primary), GoFanco 4-port |
| Pulpit / stage confidence | 1 (make/model unverified) | DP-3 (FreeShow Stage), GoFanco single |
| Overflow (chapel / fellowship area) | 2× Sony KD-70X690E (2017) | DP-4 (ffplay program), GoFanco 4-port |
| Nursery | 1 older Vizio | unknown |
| Conference room | 1 (make/model unverified), spare HDMI input | nothing |

The Cat runs to the TVs are dedicated to the GoFanco extenders, so **everything here is on Wi-Fi**.
The booth's HDMI paths are untouched.

## Design: a dedicated in-house media server + identical receivers

```
 presenter laptop (any browser)                                   each TV
 ┌───────────────────────────────┐   Wi-Fi   ┌────────────────┐   ┌───────────────────────────┐
 │ https://cast.dixonbethel.com  │ ────────► │ media server   │──►│ receiver on a spare HDMI  │
 │  1. room code / login         │  screen   │ (dedicated box)│──►│ input: idle screen with   │
 │  2. tick TVs                  │  share    │ web app, WebRTC│──►│ room code; plays casts;   │
 │  3. "Share screen" / file /   │ (WebRTC)  │ forwarder,     │   │ switches TV input via CEC │
 │     link                      │           │ file library   │   └───────────────────────────┘
 └───────────────────────────────┘           └────────────────┘
```

### The media server (dedicated; not the booth PC)
- Login page, TV picker, schedule/service lock, admin page, and a **WebRTC forwarder (SFU)**: the presenter
  uploads one stream; the server forwards a copy to each chosen TV. Forwarding, not re-encoding, so it's light.
  Open-source candidates: LiveKit, mediasoup.
- **File library:** uploaded videos/PDFs/slides (and a standing library, e.g. Bible study series) that the
  receivers download and play locally at full quality. Covers the USB-stick and DVD cases (rip once, keep).
- Keeps guests' laptops away from the booth PC entirely, and keeps casting up if the booth PC has a bad day.
- Hardware: the same model as the receivers (simplest spares) or a small fanless mini PC. Wired to the
  network if there's a jack where it's put; it only needs to be reachable from the Wi-Fi.

### Slideshows and playlists (events: weddings, funerals, banquets)
Operator use case 2026-11-15: a wedding photo slideshow on chosen TVs. Done with USB sticks today, which works;
this is a convenience, and USB sticks remain an option.
- **Upload** photos (and/or videos) on the web page, or an admin does it for the family ahead of time.
- **Settings:** seconds per photo, order or shuffle, loop, fade, optional background music (TV speakers).
- **Run now or schedule:** "Smith wedding: Sat 1:30–6:00 pm, Fellowship + Chapel TVs". Receivers switch the TVs
  on and to their input at the start (CEC) and back at the end.
- **Plays from the receiver's local copy:** no laptop stays connected, and a Wi-Fi drop doesn't interrupt it.
  The TVs can start together but needn't be frame-synced (not needed for photos).
- **Privacy:** event media auto-deleted after the event (e.g. 30 days, configurable), only admins and the uploader see it.
- Interaction with the service lock: weddings aren't services, so all TVs are available, but a schedule
  entry can't overlap a service time on the locked TVs.

### Receivers: one per TV, all identical
- **One image, one config value per box** (its TV name). Everything else, including which room it's in,
  is set on the server. Any spare can replace any receiver.
- **Kept in the repo** under `casting/`; the image is built by a script and updates are pushed to all
  receivers the same way (e.g. Ansible from `replicability/`). No hand-tuned boxes.
- **Read-only root filesystem** so a power cut can't corrupt it (the 2026-10-11 outage corrupted the booth
  PC's filesystem). Boot from a USB SSD or a high-endurance card.
- Runs a full-screen browser page. Idle: church logo, room name and **today's room code**. Cast: the stream.
- **HDMI-CEC:** turns the TV on and switches to the receiver's input when a cast starts; **switches back to
  the previous input** (e.g. the GoFanco) when it ends. Needs testing per TV (Phase 0).
- **Hardware: Raspberry Pi 5** (operator may be able to get several used ones, 2026-11-15). **Same model
  everywhere**; the server can be a Pi 5 too (prefer an 8 GB one, with an SSD for the file library).
  Count: 7 TVs (2 FOH, pulpit, 2 overflow, nursery, conference) + server = **8 Pis**; pilot = **4**.
  - **Per unit:** official 27 W USB-C power supply (5 V/5 A; weaker supplies cause throttling/USB limits),
    **micro-HDMI**→HDMI cable (Pi 5 ports are micro-HDMI; use HDMI0, the one next to USB-C), the active cooler
    or a case with a fan, and storage (high-endurance microSD, or an NVMe/USB SSD). A plastic case, not metal (Wi-Fi).
    Needs a power outlet near the TV (the TV's USB port can't power it).
  - **RAM:** 4 GB or more for receivers (full-screen Chromium); 2 GB is marginal.
  - **Video decoding caveat:** the Pi 5 has hardware decoding for **HEVC (H.265) only**, not H.264.
    Screen shares (VP8/H.264 over WebRTC) are decoded in software: expected fine at 1080p30, must be tested
    (Phase 0). Library/slideshow videos: the server converts uploads to HEVC so receivers play them in hardware.
  - Before deploying used units: update the bootloader EEPROM, check for heat damage/throttling (`vcgencmd get_throttled`).
  - **Alternatives (operator asked 2026-11-15; prices unverified):**

    | Option | Rough cost each | For | Against |
    |---|---|---|---|
    | **Raspberry Pi 5** (preferred) | ~$0 if donated + ~$30–50 accessories; ~$80–120 new | **HDMI-CEC built in**, Linux, one image | H.264 decoded in software (test) |
    | Used mini PC / thin client (Lenovo ThinkCentre Tiny, HP EliteDesk Mini, Dell Wyse 5070, HP t640) | ~$50–120 used | Hardware decoding of everything, SSD, sturdy | **No CEC** (add a USB-CEC adapter, ~$40, e.g. Pulse-Eight); many lack Wi-Fi; some only have DisplayPort; used units vary, so buy one batch of one model |
    | New N100 mini PC | ~$120–180 | Hardware decoding, Wi-Fi, full-size HDMI | No CEC (USB-CEC adapter again) |
    | Android/Google TV box or stick (onn 4K, Fire TV Stick, Google TV Streamer) + kiosk browser app | ~$25–100 | Cheapest, CEC built in, hardware decoding | Consumer device: forced updates, home screens/ads, accounts; less control, harder to keep identical and locked down |
    | Other boards (Orange Pi 5, Rock 5) | ~$80–150 | Strong video decoding | Patchy software support and CEC; not worth it |

    The **server** needn't match the receivers: a used x86 mini PC is a good server (SSD, fast HEVC conversion).

### What the receivers solve, compared with the TVs' built-in casting
| Problem | TVs' own Chromecast/DLNA | Receiver |
|---|---|---|
| Delay | ~2–6 s (estimate) | Under a second (WebRTC) |
| Room code | Sign on the wall | Shown on the TV's idle screen |
| Back to GoFanco input after a cast | Unknown, possibly needs a remote | CEC from the receiver |
| Older/unknown TVs | Only if they support Cast/DLNA | Any TV with HDMI |
| Behaviour | Varies by TV brand and firmware | Same everywhere, under our control |

### Login
- **Hostname `cast.dixonbethel.com`.** DNS is at **Porkbun** (`*.ns.porkbun.com`), which certbot/acme.sh/Caddy
  support, so the Let's Encrypt certificate is issued **and renewed automatically by DNS challenge**
  though the server is only reachable inside the building. Needs a Porkbun API key limited to this domain,
  kept on the server only (never in git).
- `cast` record → the server's local IP (or the router's local DNS). Some routers block public names that
  resolve to private IPs: test from the guest Wi-Fi.
- **Nothing is exposed to the internet.** The public domain is only used to get a certificate browsers trust
  (Let's Encrypt checks a temporary DNS TXT record, never connects to the server). Preferred: **split DNS**,
  where the church router/Wi-Fi DNS answers `cast.dixonbethel.com` with the local IP and public DNS has no
  `cast` address at all, only the renewal TXT records.
- **Why not a purely internal name** (`cast.local`, `cast.lan`, a bare IP)? Works for the name, fails for HTTPS:
  public CAs won't issue certificates for internal names, so it'd be a self-signed/private-CA certificate.
  Every guest laptop would show a full-page security warning (or need our root certificate installed), and
  browsers only allow screen sharing on HTTPS pages. Recommended against (operator asked 2026-11-15).
- **Guests:** the room code shown on the TV (changes daily). **Regulars:** named accounts.
  **Admins:** all TVs, schedule, end any cast.

### Service lock
During services the sanctuary FOH, pulpit and overflow receivers are locked: not offered on the page, and
they never send a CEC input switch. Schedule plus an admin override. Outside services **all TVs, sanctuary
included, are usable without the booth** (operator, 2026-11-15).

### Known limits
| Issue | Notes |
|---|---|
| Phones/tablets | Can't screen share from a browser; can upload a file or send a link. An AirPlay receiver (UxPlay) on the receivers is a possible later addition. |
| Audio | Tab audio from Chrome/Edge everywhere; system audio on Windows only. Plays on the TV speakers. Sanctuary = the Bravias' speakers; house sound would need the booth. |
| Wi-Fi | ~3–8 Mb/s per TV for a screen share. Check the signal at each TV. |
| Maintenance | Our own software: updates, backup, someone who understands it. Goes in the continuity plan. |

## Option under review: UniFi Display Cast Pro as the receivers (church IT's suggestion, 2026-11-15)
Church IT suggested the **UniFi Display Cast Pro (UC-Cast-Pro)** for the church network (UniFi). Per Ubiquiti's
store page/tech specs (read 2026-11-15): "managed digital signage player for HDMI displays with media content
playback, web mode, and USB-C peripheral support"; $279 (US, $327 with surcharges), power adapter and HDMI cable
not included; Wi-Fi 6, GbE with PoE (no use here, the runs are GoFanco), 8 GB RAM / 32 GB storage, up to 4K.
Managed in **UniFi Connect**. **No screen mirroring/casting protocol and no HDMI-CEC mentioned.**

Why it's attractive: IT already supports UniFi, so receivers would be managed devices in IT's own system,
and scheduled signage (announcements, slideshows) may come built in, which would shrink our software to just
the **live laptop screen share**.

Questions for IT / tests on one unit before deciding:
1. **Web mode:** does it play a live WebRTC stream in a web page (our receiver page)? That decides whether
   laptop screen sharing works through it. Does UniFi Connect have any casting feature of its own?
2. **CEC:** does it turn the TV on and switch inputs, and can the TV be put back on the GoFanco input afterwards?
3. **Signage:** can one playlist/schedule go to several displays at once? Can a non-IT person (teacher,
   wedding family, or a volunteer admin) upload a slideshow with a limited account?
4. Console/licence requirements (which UniFi console runs Connect; any subscription).
5. Cost: 7 units ≈ $2,000–2,300 with surcharges + adapters (vs donated Pis).

If 1 and 2 pass: Cast Pros as receivers + our cast server for the screen share only. If 1 fails: Cast Pros for
signage, and laptop screen sharing would need something else at the TVs that need it (the Pi design).

## Phase 0: checks before buying
| Test | How |
|---|---|
| CEC switching on and back | One of the Pi 5s on the TV's spare input: turn on, switch to it, switch back to the GoFanco input (`cec-client`). Conference room TV and one overflow TV first. Requires CEC enabled in the TV menu (Sony: "Bravia Sync") |
| Pi 5 screen-share playback | One Pi 5 playing a 1080p WebRTC screen share (browser test page) for 30 min: smooth, no throttling, CPU/temperature OK |
| Wi-Fi at each TV | Phone speed test standing at the TV |
| Network layout | Guests, server and receivers must reach each other: which Wi-Fi networks, client isolation, firewall |
| DNS | `cast` record resolves from the guest Wi-Fi |

## Phases
**Phase 1: pilot.** Server + 3 receivers (conference room + both overflow TVs). Software in `casting/`,
built and tested off the live system first (the receiver page runs in a browser window on any PC).
Overflow TVs on the service lock from day one. Hardware ~$400–700 (verify).

**Phase 2:** nursery; sanctuary FOH + pulpit once the lock and CEC switch-back are proven.

**Phase 3:** file library + event slideshows (scheduled), wall QR signs, volunteer copy in `portal/content/`, SYSTEM-STATE once live.

## Fallback: no receivers (TVs' own Chromecast/DLNA)
If receivers are ever ruled out: the same server casts to each TV's Chromecast built-in (the Sony
KD-70X690E's spec listings show Chromecast, DLNA and Miracast; unconfirmed). Costs: 2–6 s delay, no on-screen
room code, unknown whether the TVs switch back to the GoFanco input, depends on each TV's smart features.

## Open questions (operator)
Answered 2026-11-15: pilot = conference room + overflow TVs; sanctuary TVs usable without the booth;
church Wi-Fi exists; domain dixonbethel.com; conference TV has a spare HDMI input; receivers OK if identical.

Still open:
1. Phase 0 results, especially **CEC switching back to the GoFanco input**.
2. Models of the conference room, sanctuary, pulpit and nursery TVs; spare HDMI inputs on each.
3. Where the server lives (needs power and Wi-Fi or a network jack; booth room is fine physically).
4. Wi-Fi: access point make/model; guest network separate? Client isolation?
5. Who has the Porkbun account (for the `cast` record and a DNS-only API key).
6. Budget, and who would maintain it.
