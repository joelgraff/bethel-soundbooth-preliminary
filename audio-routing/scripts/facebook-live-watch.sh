#!/usr/bin/env bash
# Facebook watcher: is the church Page actually live on Facebook, and is our Page token still good?
# The booth only sends to Subsplash; Subsplash re-sends to Facebook through a link Facebook can revoke
# silently (lapsed unnoticed late Nov 2026; docs/facebook-link.md). This asks Facebook directly.
#
#   facebook-live-watch.sh            timer mode (every 5 min; acts only in the windows below)
#   facebook-live-watch.sh --now      live check now, print the result, send an alert only if NOT live
#   facebook-live-watch.sh --token    token check now, print the result (no alert)
#
# Timer mode, at most once per event each:
#   ~15 min after a scheduled start (while the booth relay is running): Page has no LIVE video -> alert
#   once a day: token rejected / expiring within 14 days / expired -> alert
# A Facebook outage or no internet is NOT an alert (we can't tell); only a clear answer from Facebook is.
#
# Config: ~/.config/soundbooth/facebook.conf (NOT in git, chmod 600; never paste the token in chat)
#   FB_PAGE_ID=<numeric Page id>        FB_PAGE_TOKEN=<Page access token>
#   FB_APP_ID=<app id>  FB_APP_SECRET=<app secret>     optional: lets us read the token's expiry date
# Test hooks: FB_API_BASE, BOOTH_FB_NOW / _LAST (epoch s), BOOTH_FB_STATE, BOOTH_FB_LIVE (0/1: booth stream state),
# BOOTH_FB_CONF, BOOTH_NOTIFY.
set -uo pipefail
CONF="${BOOTH_FB_CONF:-$HOME/.config/soundbooth/facebook.conf}"
STATE="${BOOTH_FB_STATE:-$HOME/.local/state/soundbooth/facebook}"
NOTIFY="${BOOTH_NOTIFY:-$HOME/bin/booth-notify.sh}"
API="${FB_API_BASE:-https://graph.facebook.com}"
mkdir -p "$STATE"
now="${BOOTH_FB_NOW:-$(date +%s)}"

[[ -r "$CONF" ]] || { echo "facebook-live-watch: no $CONF (not set up yet)"; exit 0; }
# shellcheck disable=SC1090
source "$CONF"
: "${FB_PAGE_ID:?}" "${FB_PAGE_TOKEN:?}"

# gfetch PATH [extra curl args]: GET, token sent in a header read from a pipe (not visible in ps).
# Prints the body; exit 0 = got an HTTP answer, 1 = no answer (network / Facebook down).
gfetch() {
    local path="$1"; shift
    curl -sS --max-time 20 -G "$API/$path" "$@" -K <(printf 'header = "Authorization: Bearer %s"\n' "$FB_PAGE_TOKEN") 2>/dev/null
}
jget() { python3 -I -c 'import json,sys
try: d=json.load(sys.stdin)
except Exception: print("BADJSON"); sys.exit()
'"$1"; }

alert() {  # alert KEY PRIORITY TITLE MESSAGE
    "$NOTIFY" --key "$1" --gap 0 --priority "$2" --tags warning "$3" "$4"
}

# live_check: prints LIVE / NOTLIVE / TOKEN / UNKNOWN
live_check() {
    local body res
    body=$(gfetch "$FB_PAGE_ID/live_videos" --data-urlencode "fields=status,title,creation_time" --data-urlencode "limit=10") || { echo UNKNOWN; return; }
    res=$(jget '
if "error" in d:
    e=d["error"]; print("TOKEN" if e.get("code") in (190,102,10,200) or e.get("type")=="OAuthException" else "UNKNOWN")
elif "data" in d:
    print("LIVE" if any(v.get("status") in ("LIVE","LIVE_NOW") for v in d["data"]) else "NOTLIVE")
else: print("UNKNOWN")' <<< "$body")
    [[ "$res" == BADJSON ]] && res=UNKNOWN
    echo "$res"
}

# token_check: prints OK / REJECTED / EXPIRING:<days> / EXPIRED / UNKNOWN
token_check() {
    local body res
    body=$(gfetch "$FB_PAGE_ID" --data-urlencode "fields=name") || { echo UNKNOWN; return; }
    res=$(jget '
if "error" in d:
    e=d["error"]; print("REJECTED" if e.get("code") in (190,102,10,200) or e.get("type")=="OAuthException" else "UNKNOWN")
elif "id" in d: print("OK")
else: print("UNKNOWN")' <<< "$body")
    [[ "$res" == BADJSON ]] && res=UNKNOWN
    if [[ "$res" == OK && -n "${FB_APP_ID:-}" && -n "${FB_APP_SECRET:-}" ]]; then
        local dbg
        dbg=$(curl -sS --max-time 20 -G "$API/debug_token" --data-urlencode "input_token=$FB_PAGE_TOKEN" \
              -K <(printf 'header = "Authorization: Bearer %s|%s"\n' "$FB_APP_ID" "$FB_APP_SECRET") 2>/dev/null) || dbg=""
        res=$(NOW="$now" jget '
import os
x=d.get("data",{})
if not x: print("OK")
elif x.get("is_valid") is False: print("EXPIRED" if x.get("expires_at") else "REJECTED")
else:
    ex=x.get("expires_at",0)
    left=(ex-int(os.environ["NOW"]))/86400 if ex else None
    print("EXPIRING:%d"%left if left is not None and left<14 else "OK")' <<< "$dbg")
        [[ "$res" == BADJSON ]] && res=OK
    fi
    echo "$res"
}

do_token_alert() {  # do_token_alert RESULT
    case "$1" in
        REJECTED|EXPIRED) alert fb-token 4 "Facebook link broken" "Facebook rejected our Page token, so the Facebook connection needs redoing (docs/facebook-link.md). Streams may not be reaching Facebook." ;;
        EXPIRING:*) alert fb-token 3 "Facebook token expiring" "The Page token expires in ${1#EXPIRING:} days; renew it (docs/facebook-link.md)." ;;
    esac
}

stream_live() {
    [[ -n "${BOOTH_FB_LIVE:-}" ]] && { [[ "$BOOTH_FB_LIVE" == 1 ]]; return; }
    systemctl --user is-active --quiet ffmpeg-srt-relay.service
}

case "${1:-}" in
    --token) token_check; exit 0 ;;
    --now)
        r=$(live_check); echo "$r"
        case "$r" in
            NOTLIVE) alert fb-notlive 4 "Not live on Facebook" "Facebook shows no live video on the church Page right now." ;;
            TOKEN)   do_token_alert REJECTED ;;
        esac
        exit 0 ;;
esac

# --- timer mode ---
to_epoch() { [[ -n "$1" && "$1" != n/a && "$1" != 0 ]] && date -d "$1" +%s 2>/dev/null || echo 0; }
last="${BOOTH_FB_LAST:-$(to_epoch "$(systemctl --user show livestream-autostart.timer -p LastTriggerUSec --value 2>/dev/null)")}"

# ~15 min after a scheduled start (window 12..18 min), once per start, only if the booth is streaming
if (( last > 0 && now > last )); then
    since=$(( now - last ))
    if (( since >= 12*60 && since < 18*60 )) && [[ "$(cat "$STATE/live" 2>/dev/null)" != "$last" ]] && stream_live; then
        r=$(live_check)
        case "$r" in
            UNKNOWN) ;;   # can't tell; try again next tick (the window allows ~2 more tries)
            *) echo "$last" > "$STATE/live"
               echo "facebook-live-watch: live check $r for start $(date -d "@$last" '+%F %H:%M')"
               case "$r" in
                   NOTLIVE) alert fb-notlive 4 "Not live on Facebook" "The booth stream is live, but Facebook shows no live video on the church Page. Check the Facebook link in Subsplash (docs/facebook-link.md)." ;;
                   TOKEN)   do_token_alert REJECTED; echo "$now" > "$STATE/token" ;;
               esac ;;
        esac
    fi
fi

# daily token check
tlast=$(cat "$STATE/token" 2>/dev/null); [[ "$tlast" =~ ^[0-9]+$ ]] || tlast=0
if (( now - tlast >= 86400 )); then
    r=$(token_check)
    if [[ "$r" != UNKNOWN ]]; then
        echo "$now" > "$STATE/token"
        echo "facebook-live-watch: token $r"
        do_token_alert "$r"
    fi
fi
exit 0
