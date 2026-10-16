# Second camera plan (balcony) — 2026-10-15

Status: **planning**, nothing installed. Source: operator discussion, site photos, and the 1969
original blueprints (17 pages, kept outside this repo; the balcony is NOT on them — it was added later).

## Decisions

- Second camera: same model as the existing one, **PTZOptics PT12X-SDI, Gen 2 or later** (out of
  production; buying used). 1080p, 12x zoom, 72.5 deg wide end.
- **Stay 1080p. No 4K pipeline.** The ATEM Mini Extreme is HD-only (1080p max), the PT12X is 1080p,
  and Subsplash tops out at 1080p. 4K only makes sense as a future switcher + camera + capture replacement.
- Power: PTZOptics G2 family accepts 12 V DC **or PoE 802.3af** (datasheets; not verified for the
  operator's exact `-xx` variant — test a used unit on a PoE port on arrival). ~12 W max each.
- Video to the ATEM: **50 ft 3G-SDI (75 ohm BNC)** to an **SDI -> HDMI converter** near the ATEM
  (e.g. Blackmagic Mini Converter SDI to HDMI 6G), into a free ATEM HDMI input (Mini Extreme has 8).
  HDMI directly over 50 ft is unreliable without an active cable.
- Network/PoE switch and cable runs: **sorted by the operator** (8-port 802.3af/at suggested).
  New camera needs a static IP on the camera subnet (same one as the health camera, see
  `~/.config/soundbooth/camera.conf`; not tracked) and an entry there / in the dashboard widgets.
- Cameras are matched by hand: same color profile, manual white balance and exposure on both.
  Match on the program feed (ATEM color/CCU controls over Ethernet).

## Position

- Existing camera: on the **centerline, ~60 ft from the pulpit, directly under the front of the balcony**.
- New camera: **far right of the balcony facing front, ~25 ft right of the centerline, ~8 ft higher**,
  about the same distance from the pulpit.
  - 25 ft / 60 ft = about 22 deg off axis: a useful alternate angle. Keep under ~30 deg.
  - Downward tilt at the pulpit only ~9 deg (stage is only ~15 in high: two 7.75 in risers).

## What the blueprints add (original building, 1969)

- Sanctuary is a **fan**: half-width from centerline 11.1, 14.5, 21.25, 28.0, 34.75, 41.5 ft from the
  stage end to the rear (about 22 ft wide at the chancel, ~83 ft at the back). 3,800 sq ft.
  So 25 ft right of center is well inside the rear wall (~41 ft); 30-35 ft is possible.
- Roof rises toward the entry end: wall legs 9'4"-11'4", ridge 24 ft above them at the widest truss
  (center ceiling at the balcony ~30+ ft above floor). The camera will need a pole or wall bracket,
  not a flush ceiling mount.
- The dark curved columns are **glulam arches on concrete piers (structural)**. Do not drill or notch
  them; use a non-penetrating clamp or wall framing, and check with whoever approves building changes.
- The large translucent gable is on the entry end, **behind the balcony**: no backlight for a camera
  looking at the stage, but expect strong daytime light toward the front.

## Site notes from photos

- Balcony rail has turned posts; the lens must sit **above the top rail** or the posts cross the pulpit.
- Bright pale-green baptistry and white walls show through the opening behind the cross: manual
  exposure/white balance; from 22 deg off axis more of the opening is visible than from center.
- Frosted side windows and the two wall-mounted TVs may appear in wide shots (TV showing the program
  feed = delayed echo; bright slides = blown exposure). Check the wide preset.
- The right-side column + TV is close to the camera and may partly block tight drummer shots.
- Don't mount to the center beam that carries the ceiling fan.

## Presets (to create)

Wide stage, pulpit tight, pulpit medium, worship team, choir, communion/table if used. Set manual
exposure + white balance first, then store presets on the camera; moderate recall speed; test recall in
ATEM preview before taking it live.

## Open items

- [ ] Measure lens height above the balcony floor and line distance to the pulpit.
- [ ] Phone test from the proposed spot: pulpit, worship team, drummer, choir.
- [ ] Confirm ATEM HDMI input number for the new camera (label it in the ATEM and dashboard).
- [ ] Verify PoE on the used camera before relying on it.
- [ ] Add the camera to `camera.conf` / dashboard widgets once it has an IP.

## Related: stream quality (same day)

Live stream is 1080p30 libx264. Plan to step bitrate 4000k -> 5000k -> 6000k (cap) and preset
`fast` -> `medium`; step 1 applied but unverified (ATEM off). See STATUS.md.
