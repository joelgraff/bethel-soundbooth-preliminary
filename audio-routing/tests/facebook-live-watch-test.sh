#!/bin/bash
# Tests for facebook-live-watch.sh against a fake Graph API (local python server). Alerts are DRY-RUN. exit 0 = pass.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; S="$HERE/../scripts"
W="$(mktemp -d)"; trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$W"' EXIT
FAILED=0
check() { if eval "$2"; then echo "  ok   - $1"; else echo "  FAIL - $1"; FAILED=$((FAILED+1)); fi; }
PORT=$((20000 + RANDOM % 20000))
cat > "$W/srv.py" <<PY
import http.server, json, os
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_GET(self):
        mode=open("$W/mode").read().strip()
        auth=self.headers.get("Authorization","")
        if "tok" not in auth and "debug_token" not in self.path and mode!="down": mode="rejected"
        if mode=="down": self.send_response(503); self.end_headers(); return
        if mode=="rejected": body={"error":{"type":"OAuthException","code":190,"message":"bad"}}
        elif "debug_token" in self.path: body={"data":{"is_valid":True,"expires_at":int(open("$W/exp").read())}}
        elif "live_videos" in self.path: body={"data":[{"status":"LIVE" if mode=="live" else "VOD"}]}
        else: body={"id":"123","name":"Church"}
        self.send_response(200); self.end_headers(); self.wfile.write(json.dumps(body).encode())
http.server.HTTPServer(("127.0.0.1",$PORT),H).serve_forever()
PY
python3 -I "$W/srv.py" & sleep 1
cat > "$W/facebook.conf" <<EOF2
FB_PAGE_ID=123
FB_PAGE_TOKEN=tok
EOF2
export FB_API_BASE="http://127.0.0.1:$PORT" BOOTH_FB_CONF="$W/facebook.conf" BOOTH_FB_STATE="$W/st" BOOTH_FB_LIVE=1
export BOOTH_NOTIFY_DRY_RUN=1 BOOTH_NOTIFY_STATE="$W/ns" BOOTH_NOTIFY_SPOOL="$W/sp" BOOTH_NOTIFY_CONF="$W/n.conf" BOOTH_NOTIFY="$S/booth-notify.sh"
echo "NTFY_TOPIC=t" > "$W/n.conf"
T0=1800000000

echo "== live check, 15 min after a start"
echo live > "$W/mode"; rm -rf "$W/st" "$W/ns"
o=$(BOOTH_FB_NOW=$((T0+900)) BOOTH_FB_LAST=$T0 "$S/facebook-live-watch.sh" 2>&1)
check "live on Facebook: no alert" '[[ "$o" != *"Not live on Facebook"* && "$o" == *"live check LIVE"* ]]'
echo vod > "$W/mode"; rm -rf "$W/st" "$W/ns"
o=$(BOOTH_FB_NOW=$((T0+900)) BOOTH_FB_LAST=$T0 "$S/facebook-live-watch.sh" 2>&1)
check "not live on Facebook: alert" '[[ "$o" == *"Not live on Facebook"* ]]'
o=$(BOOTH_FB_NOW=$((T0+960)) BOOTH_FB_LAST=$T0 "$S/facebook-live-watch.sh" 2>&1)
check "...only once per start" '[[ "$o" != *"Not live on Facebook"* ]]'
o=$(BOOTH_FB_LIVE=0 BOOTH_FB_NOW=$((T0+900)) BOOTH_FB_LAST=$T0 BOOTH_FB_STATE="$W/st2" "$S/facebook-live-watch.sh" 2>&1)
check "booth not streaming: no Facebook alert (preflight covers it)" '[[ "$o" != *"Not live on Facebook"* ]]'
echo down > "$W/mode"
o=$(BOOTH_FB_NOW=$((T0+900)) BOOTH_FB_LAST=$T0 BOOTH_FB_STATE="$W/st3" "$S/facebook-live-watch.sh" 2>&1)
check "Facebook unreachable: no alert" '[[ "$o" != *"Facebook"*"alert"* && "$o" != *"Not live on Facebook"* && "$o" != *"link broken"* ]]'
o=$(BOOTH_FB_NOW=$((T0+100)) BOOTH_FB_LAST=$T0 BOOTH_FB_STATE="$W/st4" "$S/facebook-live-watch.sh" 2>&1)
check "5 min after start: nothing yet" '[[ "$o" != *"Not live"* ]]'

echo "== token"
echo live > "$W/mode"
check "good token: OK" '[[ "$("$S/facebook-live-watch.sh" --token)" == OK ]]'
printf "FB_PAGE_ID=123\nFB_PAGE_TOKEN=bad\n" > "$W/bad.conf"
o=$(BOOTH_FB_CONF="$W/bad.conf" "$S/facebook-live-watch.sh" --token 2>&1)
check "token rejected is detected" '[[ "$o" == REJECTED ]]'
echo live > "$W/mode"
printf 'FB_PAGE_ID=123\nFB_PAGE_TOKEN=tok\nFB_APP_ID=1\nFB_APP_SECRET=s\n' > "$W/facebook.conf"
echo $((T0+5*86400)) > "$W/exp"
o=$(BOOTH_FB_NOW=$T0 "$S/facebook-live-watch.sh" --token)
check "expiring in 5 days" '[[ "$o" == EXPIRING:5 ]]'
echo 0 > "$W/exp"
o=$(BOOTH_FB_NOW=$T0 "$S/facebook-live-watch.sh" --token)
check "never expires: OK" '[[ "$o" == OK ]]'
echo rejected > "$W/mode"; rm -rf "$W/st" "$W/ns"
o=$(BOOTH_FB_NOW=$T0 "$S/facebook-live-watch.sh" 2>&1)
check "daily check, rejected token: alert" '[[ "$o" == *"Facebook link broken"* ]]'
o=$(BOOTH_FB_NOW=$((T0+3600)) "$S/facebook-live-watch.sh" 2>&1)
check "...once a day" '[[ "$o" != *"Facebook link broken"* ]]'
echo "== no config"
o=$(BOOTH_FB_CONF="$W/none" "$S/facebook-live-watch.sh" 2>&1)
check "no config: quiet exit" '[[ "$o" == *"not set up yet"* ]]'
(( FAILED )) && { echo "=== $FAILED FAILED ==="; exit 1; }; echo "=== all passed ==="
