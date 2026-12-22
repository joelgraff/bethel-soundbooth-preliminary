# Facebook link (via Subsplash)

**Short version:** the booth does not talk to Facebook. It sends one stream to Subsplash (SRT). If our
streams show on Facebook, that is Subsplash re-sending them through a Facebook account/Page linked in the
**Subsplash dashboard**. Facebook can revoke that link without any warning, and neither Facebook nor Subsplash
is known to send a notice.

## What happened

- 2026-12-06 (operator): Facebook appeared to have disconnected us "a couple of weeks ago" (about late
  Nov 2026) with no notification. Suspected cause: Facebook's periodic revocation of third-party access.
  Not confirmed. The booth's logs can't show it (the link lives in Subsplash).
- 2026-12-20 (operator): Facebook "did not livestream properly" during the Sunday service. The booth's SRT relay to Subsplash
  dropped at 09:41:10 during two short ISP outages (8 s + 5 s; `wan-watch`) and was back at 09:41:36; the booth's own
  stream was fine afterwards. Whether Subsplash resumed the Facebook broadcast after that gap is unknown from here.
  Open: did the Page show the video before 09:41 and not after? (If yes: Subsplash does not rejoin a Facebook live after
  an SRT reconnect; if no: the link itself was down, see "Check" below.)
- Music licensing background: the digital CCLI licence was discontinued after YouTube/Facebook issued DMCA
  takedowns anyway; see `docs/planning/documentation-plan.md`.

## Check (monthly; the Ready alert before a service reminds us)

1. Open https://dashboard.subsplash.com/-d/#/media/live and find the Facebook connection (live / social
   integrations settings).
2. It should show as connected. If it asks to reconnect, or shows an error, go to "Reconnect".
3. Better proof: schedule a short test event and confirm it appears on the Facebook Page.

## Reconnect

1. Sign in to Facebook as an **admin of the church Page** (the account that linked it last time, if known).
2. In the Subsplash dashboard, remove the Facebook connection and add it again; approve all permissions.
3. Test with a short scheduled event. Note the date here.

## Usual reasons Facebook drops it

Password change on the linking account, change of that account's role on the Page, a Facebook security
checkpoint, or the token simply expiring (typically every 60–90 days). If it keeps dropping, link it with an
account that is a stable Page admin.

## Open questions (fill in)

- [ ] Which Facebook account/Page is linked, and who holds its login?
- [ ] Exact menu path in Subsplash for the connection (not verified from the booth).
- [ ] Date the connection was last working and the date we reconnected.

## Reminder mechanism

`audio-routing/scripts/booth-preflight.sh` adds one line to the "Ready for the stream" alert at most every
28 days (state: `~/.local/state/soundbooth/preflight/fb-reminder`). It is a reminder only; the booth cannot
detect the disconnect itself.

## Facebook watcher (API)

`audio-routing/scripts/facebook-live-watch.sh` (timer `facebook-live-watch.timer`, every 5 min) asks Facebook
directly. ~15 min after a scheduled start, if the booth is streaming and the Page shows no LIVE video, it sends
"Not live on Facebook". Once a day it checks the Page token ("Facebook link broken" / "expiring"). Facebook being
unreachable is never an alert. It does nothing until `~/.config/soundbooth/facebook.conf` exists
(chmod 600, not in git, never paste the token in chat):

```
FB_PAGE_ID=<numeric Page id>
FB_PAGE_TOKEN=<Page access token>
FB_APP_ID=<app id>            # optional, with the secret: lets us read the token's expiry date
FB_APP_SECRET=<app secret>
```

Manual: `~/bin/facebook-live-watch.sh --now` (live check) or `--token`. Tests: `audio-routing/tests/facebook-live-watch-test.sh`.
**Unverified against real Facebook:** whether `live_videos` lists streams that Subsplash pushes; confirm during the
first real stream and adjust (e.g. read `/videos`) if it stays empty.
