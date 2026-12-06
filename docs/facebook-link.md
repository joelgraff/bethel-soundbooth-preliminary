# Facebook link (via Subsplash)

**Short version:** the booth does not talk to Facebook. It sends one stream to Subsplash (SRT). If our
streams show on Facebook, that is Subsplash re-sending them through a Facebook account/Page linked in the
**Subsplash dashboard**. Facebook can revoke that link without any warning, and neither Facebook nor Subsplash
is known to send a notice.

## What happened

- 2026-12-06 (operator): Facebook appeared to have disconnected us "a couple of weeks ago" (about late
  Nov 2026) with no notification. Suspected cause: Facebook's periodic revocation of third-party access.
  Not confirmed. The booth's logs can't show it (the link lives in Subsplash).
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
