# UPS (battery backup) plan

Status: **proposal, nothing purchased or installed** (2026-10-11). Written after a power outage
at 10:34 during the Sunday 2026-10-11 service that cut the ATEM's disk recording mid-file and left
the PC needing a filesystem recovery on its next boot. Source: a research pass run during that
session (general UPS guidance, not measured figures for this room).

See also `docs/church-power-backup-plan.md` for building-wide options (portable/standby
generator, battery storage, critical-loads subpanel) and their cost.

## Is a UPS worth it?

Yes. Two things were lost or put at risk by one short outage:

- the ATEM's recording to disk (a file cut mid-write is often unplayable),
- the PC's filesystem (it had to recover its journal on the next boot), plus a failed reboot.

## Switch-over speed

| UPS type | Transfer time | Notes |
|---|---|---|
| Line-interactive | about 2–10 ms | Good fit for this room. |
| Online (double-conversion) | none | No transfer at all; costs more. |
| Cheap standby | about 10 ms or more | Usually fine for a PC, but not preferred here. |

PC power supplies ride through about 15–20 ms, so the computer does not notice a line-interactive
or online unit switching.

## What to protect, in priority order

1. **The PC and the ATEM with its recording disk** — prevents a cut recording and a dirty shutdown.
2. **The camera and its PoE injector / power supply.**
3. **The network chain to the internet** (switch, router, modem). If the router loses power the
   stream dies even with the PC up.
4. **The PreSonus 32SX**, so FOH audio does not drop mid-service.
5. **The HDMI extender and overflow TVs**, if they should stay on.

The whole room (amps, lighting, large TVs) is not realistic on a normal UPS.

## Sizing

- Add up the watts on each device's label, or measure with a plug-in watt meter. **No figures for
  this room have been collected yet** — fill in the table below.
- Aim for **10–15 minutes of runtime at the real load**: covers short outages and leaves time for a
  clean shutdown.
- Choose a model with a **USB data port**, so the PC can shut itself down when the battery is low.
- Leave headroom (the common rule of thumb is to load a UPS to no more than about 80% of its
  watt rating).

| Device | Watts (measured / label) | On UPS? |
|---|---|---|
| PC (Ryzen 5 3600X + WX 3200) | | |
| ATEM Mini Extreme + T9 recording disk | | |
| PTZOptics camera + PoE injector | | |
| Switch / router / modem | | |
| PreSonus StudioLive 32SX | | |
| HDMI extender(s) + overflow TVs | | |
| **Total** | | |

## On this machine

- No UPS software or device is installed (no `nut`, no `apcupsd`, no UPS on USB as of 2026-10-11).
- Once a unit with a USB data port is connected, automatic shutdown on low battery is a small job:
  - install `nut` (Network UPS Tools), configure the USB driver and `upsmon` to shut the PC down
    cleanly;
  - add a UPS check to `soundbooth-health.sh` (on battery / battery low) and show it in the
    dashboard health panel.
- Order of shutdown matters for the recording: stop the ATEM recording before powering the PC
  down. `atem-record-follow.service` stops it ~2 minutes after the stream ends; on a low-battery
  shutdown it should be told to stop immediately (`atem-record.py stop`) first.

## Independent of a UPS: restore on AC power loss

Set the BIOS option **"Restore on AC/Power Loss" to "Power On"** so the PC restarts by itself when
power returns. Check it after the P10.62 BIOS flash (2026-10-09), which may have reset it; it
cannot be seen from the operating system.

## Open items

- [ ] Measure or look up the wattage of each device (table above).
- [ ] Decide what goes on the UPS (priority list) and whether one unit or two (PC/ATEM/network
      versus audio/video).
- [ ] Choose and buy a unit (line-interactive or online, USB data port, 10–15 min at real load).
- [ ] Install and configure `nut`; add the health check and dashboard indicator.
- [ ] Check BIOS "restore on AC power loss".
