# Subsplash push notifications as a booth-alert channel (future)

Status: **not started — waiting on API access.** Recorded 2026-11-18.

## Why

Booth alerts (`booth-notify.sh`) go to Pushover (the steward, $5 app) and ntfy. Volunteers should not have to
buy an app. Subsplash is already the church's platform and volunteers may already have the church app, so a
private **"Soundbooth Alerts" topic** in the church app would cost them nothing. (Telegram is the interim free
channel for volunteers.)

## What Subsplash said (their support chatbot, 2026-11-18; not yet confirmed by a person or the docs)

1. **API access is not on by default.** Eligibility and options go through the church's Subsplash
   **Client Success Manager** (may depend on the plan / cost extra — ask).
2. **Developer documentation:** request it at <https://developer.subsplash.com/form/>
   (full guides + API reference).
3. **Credentials** are provisioned once the plan includes API access (client id/secret or a token).
4. **REST API:** base URL `https://core.subsplash.com`; requests carry a **Bearer token (JWT)** in the
   `Authorization` header.
5. **Resources:** **Notifications**, **Topics**, **Topic subscriptions** — publish to a topic (e.g.
   "Soundbooth Alerts"); app users subscribed to it receive the push.
6. Their suggested flow matches ours: monitoring script detects an issue -> calls the API -> notification
   published to the topic -> subscribers get it in the app.

## How it would plug in (small)

`booth-notify.sh` already sends every alert to each configured service; Subsplash would be one more block in
its `send()` function, like Pushover/Telegram:

- `~/.config/soundbooth/notify.conf` (mode 600, never in git): `SUBSPLASH_CLIENT_ID`, `SUBSPLASH_CLIENT_SECRET`
  (or a token), `SUBSPLASH_TOPIC_ID`.
- If the credential is a client id/secret, fetch and cache a short-lived JWT (refresh before expiry) — a tiny
  helper, so a failed token refresh never blocks the other channels.
- Map our priorities (1-5) to whatever the notification API supports (sound / silent).
- Same spool-and-resend when the internet is down; tests in `audio-routing/tests/booth-alerts-test.sh`
  (dry run; no real sends).

## Questions to settle first

- **Cost / plan:** is API access included in the church's plan or an add-on?
- **Topic privacy:** can a topic be hidden or invite-only? (2016-era Subsplash *groups* were open — "anyone can
  join". Alerts are not sensitive, but a public topic would invite confusion.)
- **Rate limits** and whether a high-priority / time-sensitive push exists (for "Stream NOT started").
- **Token lifetime** and how credentials are rotated; who in the church owns them (continuity plan, Phase 1).
- Can notifications be **sent to a topic without appearing in the app's public message history**?

## Next steps

1. Steward: ask the Client Success Manager about API access (and cost); submit the developer-docs form.
2. When docs + credentials arrive: read the Notifications/Topics reference, create the "Soundbooth Alerts"
   topic, add the `send()` block + tests, send one test, then let volunteers subscribe.
3. Decide whether Telegram stays as a backup or is retired.
