# Short internet drops seen from the soundbooth PC (for IT)

**Prepared 2026-12-20.** All times are US Central (CST, UTC−6), to the second.

## Summary

Between 2026-12-13 and 2026-12-20 the soundbooth PC recorded **23 short internet drops**, each **4–17 seconds**,
usually two or three within a minute, at all hours (about a third between 3 and 6 AM, when nothing was streaming). During every one of them
**the church router (192.168.2.1) kept answering**, while both Cloudflare (1.1.1.1) and Google (8.8.8.8) stopped
answering at the same time. The break is therefore **beyond the router's LAN side**: the router's internet (WAN)
side, the cable modem, or Comcast.

These drops are too short to show on most monitoring (router uptime, or checks once a minute), which may be why
nothing was seen. They are usually recorded in the **cable modem's event log**.

## Evidence that real traffic failed, not just pings

Sunday 2026-12-20, during the livestream:

| Time | What happened |
|------|---------------|
| 09:40:54 | Internet stops answering (router still answering) |
| 09:41:00 | Internet back (8 s) |
| 09:41:10 | The livestream connection to Subsplash (SRT, `live-rs.subsplash.com:8080`) fails: input/output error |
| 09:41:16 | Internet stops answering again (router still answering) |
| 09:41:19 | Internet back (5 s) |
| 09:41:36 | Livestream reconnected automatically (about 26 s off air) |

Facebook, which receives the stream from Subsplash, was also reported as not streaming properly that morning.

## Network path from the booth

```
booth PC (192.168.2.x, wired, 1 Gb/s, no link drops logged)
  → 192.168.2.1      church router (answered throughout every drop)
  → 96.120.26.221    first Comcast hop
  → 68.86.x / 96.110.x Comcast → Cloudflare → 1.1.1.1
```

## Every drop recorded (router answering in all of them)

| Date | Start | Length |
|------|-------|--------|
| 2026-12-13 | 05:04:34 | 4 s |
| 2026-12-13 | 05:07:59 | 5 s |
| 2026-12-13 | 05:08:40 | 5 s |
| 2026-12-13 | 07:28:59 | 8 s |
| 2026-12-13 | 07:29:13 | 5 s |
| 2026-12-13 | 07:30:11 | 4 s |
| 2026-12-13 | 11:50:07 | 4 s |
| 2026-12-13 | 11:50:34 | 12 s |
| 2026-12-13 | 20:18:59 | 4 s |
| 2026-12-13 | 20:19:09 | 4 s |
| 2026-12-14 | 04:23:36 | 17 s |
| 2026-12-14 | 04:24:06 | 4 s |
| 2026-12-15 | 18:29:56 | 4 s |
| 2026-12-16 | 03:39:40 | 5 s |
| 2026-12-16 | 03:40:21 | 4 s |
| 2026-12-16 | 03:40:40 | 4 s |
| 2026-12-16 | 14:30:17 | 16 s |
| 2026-12-16 | 14:31:21 | 4 s |
| 2026-12-20 | 09:40:54 | 8 s |
| 2026-12-20 | 09:41:16 | 5 s |
| 2026-12-20 | 10:53:25 | 4 s |
| 2026-12-20 | 10:53:38 | 4 s |
| 2026-12-20 | 11:18:19 | 5 s |

(Start = when the booth first counted the drop, after two failed checks 2 s apart, so the real start is up to
about 2 s earlier. Lengths are to about ±2 s.)

## How it was measured

Every 2 seconds the booth pinged 1.1.1.1; if that failed, 8.8.8.8; if both failed, the router. A drop was only
counted after two failed rounds in a row, so a single lost packet was never counted.

## What we're asking

1. The **cable modem's event log** for these times: T3/T4 timeouts, "partial service", ranging or resync entries.
2. The **router's WAN log** (link down/up, DHCP renewals, failover) for the same times.
3. If those show nothing: ask **Comcast** to check the line's history (upstream noise, signal levels) for these times.

## What changes on our side

At the church's request the booth no longer checks the network around the clock, and its checks now follow
written limits:

- **Internet:** checked only when the livestream fails (or by hand): one ping every 10 seconds, with Google, a web
  connection and the router tried only if that ping fails; at most 15 minutes per run and 4 runs a day; one short
  path trace (about 30 small packets) at most every 30 minutes. Before, it pinged every 2 seconds all day.
- **Inside the building:** the camera and the ATEM video switcher are checked only around a livestream, at most
  every 30 seconds (camera) or once a minute (ATEM).

A future drop will show whether the break is at the modem or cable line (the first Comcast hop stops answering)
or further into Comcast (it keeps answering).
