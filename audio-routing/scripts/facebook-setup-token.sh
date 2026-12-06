#!/usr/bin/env bash
# One-time helper: turn a fresh Graph API Explorer USER token into the long-lived PAGE token the booth watcher
# needs, and write ~/.config/soundbooth/facebook.conf (chmod 600). Secrets are typed hidden and never printed,
# never put on a command line, never pasted into a chat.
#   bash facebook-setup-token.sh            (run it yourself in a terminal)
# Prompts: app id, app secret (Meta app > Settings > Basic), the short-lived user token from the Explorer.
set -uo pipefail
CONF="${BOOTH_FB_CONF:-$HOME/.config/soundbooth/facebook.conf}"
API="${FB_API_BASE:-https://graph.facebook.com}"
read -rp "App ID: " APP_ID
read -rsp "App secret (hidden): " APP_SECRET; echo
read -rsp "Fresh user token from the Graph API Explorer (hidden): " SHORT; echo
[[ -n "$APP_ID" && -n "$APP_SECRET" && -n "$SHORT" ]] || { echo "all three are required"; exit 1; }

# curl config on a pipe keeps secrets out of ps and out of shell history
LONG=$(curl -sS --max-time 20 -G "$API/oauth/access_token" -K <(
    printf 'data-urlencode = "grant_type=fb_exchange_token"\ndata-urlencode = "client_id=%s"\ndata-urlencode = "client_secret=%s"\ndata-urlencode = "fb_exchange_token=%s"\n' "$APP_ID" "$APP_SECRET" "$SHORT") \
  | python3 -I -c 'import json,sys
d=json.load(sys.stdin)
print(d.get("access_token") or "ERR:"+d.get("error",{}).get("message","unknown"))')
[[ "$LONG" == ERR:* || -z "$LONG" ]] && { echo "Token exchange failed: ${LONG#ERR:} (the user token may have expired: generate a new one)"; exit 1; }

PAGES=$(curl -sS --max-time 20 -G "$API/me/accounts" --data-urlencode "fields=id,name,access_token" -K <(printf 'header = "Authorization: Bearer %s"\n' "$LONG"))
LIST=$(python3 -I -c 'import json,sys
d=json.load(sys.stdin)
if "error" in d: print("ERR:"+d["error"].get("message","")); sys.exit()
for i,p in enumerate(d.get("data",[])): print("%d\t%s\t%s"%(i,p["id"],p["name"]))' <<< "$PAGES")
[[ "$LIST" == ERR:* ]] && { echo "me/accounts failed: ${LIST#ERR:}"; exit 1; }
[[ -z "$LIST" ]] && { echo "No Pages returned. If the Page belongs to a Business portfolio, add business_management and try again."; exit 1; }
echo "$LIST"
read -rp "Number of the church Page: " N
OUT=$(python3 -I -c 'import json,sys
d=json.load(sys.stdin)["data"][int(sys.argv[1])]
print(d["id"]); print(d["access_token"]); print(d["name"])' "$N" <<< "$PAGES") || { echo "bad choice"; exit 1; }
PAGE_ID=$(sed -n 1p <<< "$OUT"); PAGE_TOKEN=$(sed -n 2p <<< "$OUT"); NAME=$(sed -n 3p <<< "$OUT")

mkdir -p "$(dirname "$CONF")"
[[ -f "$CONF" ]] && cp -p "$CONF" "$CONF.bak-$(date +%Y%m%d-%H%M%S)"
umask 077
{ printf 'FB_PAGE_ID=%s\nFB_PAGE_TOKEN=%s\nFB_APP_ID=%s\nFB_APP_SECRET=%s\n' "$PAGE_ID" "$PAGE_TOKEN" "$APP_ID" "$APP_SECRET"; } > "$CONF"
chmod 600 "$CONF"
echo "Saved $CONF for Page: $NAME"
echo "Next: ~/bin/facebook-live-watch.sh --token   then   ~/bin/facebook-live-watch.sh --now"
