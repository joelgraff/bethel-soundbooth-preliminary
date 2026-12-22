#!/bin/bash
# Behavioural test for audio-routing/sway/config: runs the REAL config headless (4 virtual
# outputs standing in for DP-1..DP-4, stand-in GTK windows with the app_ids/titles of the booth
# apps) and checks window placement + that unplugging/re-plugging the DP-2 stand-in moves nothing
# else. Needs: sway, python3-gi (GTK3). Touches nothing on the real session. exit 0 = pass.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
CONF="$HERE/../sway/config"
WORK="$(mktemp -d)"; trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$WORK"' EXIT
FAILED=0
check() { if eval "$2"; then echo "  ok   - $1"; else echo "  FAIL - $1"; FAILED=$((FAILED+1)); fi; }

# test config: virtual outputs, no exec/bar/session plumbing, spare name for the re-created DP-2
sed -e 's/DP-/HEADLESS-/g' -e '/^exec /d' -e '/^bar {/,/^}/d' \
    -e "s|~/bin/sway-booth-layout.sh|$HERE/../scripts/sway-booth-layout.sh|g" "$CONF" > "$WORK/config"
sed -i 's/^workspace primary output HEADLESS-2$/workspace primary output HEADLESS-2 HEADLESS-5/' "$WORK/config"
# the test compositor tells us its own Wayland display (never guess: the real desktop has one too)
echo "exec sh -c 'echo \$WAYLAND_DISPLAY > $WORK/wld'" >> "$WORK/config"

cat > "$WORK/win.py" <<'PY'
import sys, gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib
GLib.set_prgname(sys.argv[1])
w = Gtk.Window(title=sys.argv[2]); w.set_default_size(300, 200); w.add(Gtk.Label(label=sys.argv[2]))
w.connect("destroy", Gtk.main_quit); w.show_all(); Gtk.main()
PY

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
env -u WAYLAND_DISPLAY -u DISPLAY -u SWAYSOCK WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=4 \
    WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman sway -c "$WORK/config" >"$WORK/sway.log" 2>&1 &
SWAYPID=$!
SOCK=""
for _ in $(seq 1 50); do SOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*.$SWAYPID.sock 2>/dev/null | head -1); [[ -n "$SOCK" ]] && break; sleep 0.2; done
[[ -n "$SOCK" ]] || { echo "sway did not start"; cat "$WORK/sway.log" | tail -5; exit 1; }
export SWAYSOCK="$SOCK"
for _ in $(seq 1 50); do [[ -s "$WORK/wld" ]] && break; sleep 0.2; done
WLD=$(cat "$WORK/wld" 2>/dev/null)
[[ -n "$WLD" ]] || { echo "could not learn the test compositor's WAYLAND_DISPLAY"; exit 1; }
[[ "$WLD" != "${REAL_WAYLAND_DISPLAY:-wayland-0}" ]] || { echo "refusing: test display == real display"; exit 1; }

declare -A WINPID
# Stand-ins are killed by their saved PID, never `pkill -f <pattern>`: a pattern also matches any
# shell whose command line contains this script's text (that killed the caller once, 2026-11-17).
start() { env -u DISPLAY WAYLAND_DISPLAY=$WLD GDK_BACKEND=wayland python3 "$WORK/win.py" "$1" "$2" >/dev/null 2>&1 & WINPID[$2]=$!; sleep 0.8; }
start freeshow  Primary
start freeshow  Stage
start freeshow  FreeShow
start ffplay    "Soundbooth Program"
start spotify    Spotify
start SoundboothWidgetCamera     Camera
start SoundboothWidgetLivestream Livestream
start SoundboothWidgetOps        Operations
sleep 1

# helper: "<workspace>|<output>|<fullscreen?>" for a window title
where() { swaymsg -t get_tree -r | python3 -I -c "
import json,sys
t=json.load(sys.stdin); want=sys.argv[1]
def walk(n,ws,out):
    if n.get('type')=='output': out=n['name']
    if n.get('type')=='workspace': ws=n['name']
    if n.get('name')==want and n.get('pid'): print(f\"{ws}|{out}|{n.get('fullscreen_mode',0)}\"); return True
    for c in n.get('nodes',[])+n.get('floating_nodes',[]):
        if walk(c,ws,out): return True
walk(t,None,None)" "$1"; }
outpos() { swaymsg -t get_outputs -r | python3 -I -c "
import json,sys
for o in json.load(sys.stdin):
    if o['name']==sys.argv[1]: print(o['rect']['x'],o['rect']['y'],o['rect']['width'],o['rect']['height'])" "$1"; }

echo "== placement"
check "Primary -> workspace primary on output 2, fullscreen" '[[ "$(where Primary)" == "primary|HEADLESS-2|1" ]]'
check "Stage -> workspace stage on output 3, fullscreen"     '[[ "$(where Stage)" == "stage|HEADLESS-3|1" ]]'
check "Soundbooth Program -> workspace program on output 4, fullscreen" '[[ "$(where "Soundbooth Program")" == "program|HEADLESS-4|1" ]]'
check "FreeShow main -> workspace booth on output 1, not fullscreen"    '[[ "$(where FreeShow)" == "booth|HEADLESS-1|0" ]]'
check "camera widget on workspace booth, output 1"     '[[ "$(where Camera)" == "booth|HEADLESS-1|0" ]]'
check "livestream widget on workspace booth, output 1" '[[ "$(where Livestream)" == "booth|HEADLESS-1|0" ]]'
check "ops widget on workspace booth, output 1"        '[[ "$(where Operations)" == "booth|HEADLESS-1|0" ]]'
check "output 1 is 3440x1440 at 0,0"  '[[ "$(outpos HEADLESS-1)" == "0 0 3440 1440" ]]'
check "output 3 is at 5360,0"         '[[ "$(outpos HEADLESS-3)" == "5360 0 1920 1080" ]]'

# helper: "x y w h tiled|floating" for a window title
rect() { swaymsg -t get_tree -r | python3 -I -c "
import json,sys
t=json.load(sys.stdin); want=sys.argv[1]
def walk(n,fl):
    if n.get('name')==want and n.get('pid'):
        r=n['rect']; print(r['x'],r['y'],r['width'],r['height'],'floating' if fl else 'tiled'); return True
    for c in n.get('nodes',[]):
        if walk(c,fl): return True
    for c in n.get('floating_nodes',[]):
        if walk(c,True): return True
walk(t,False)" "$1"; }

echo "== booth layout (sway-booth-layout.sh): FreeShow 1640 | Spotify 860 | Camera/Ops 470 | Livestream 470"
# the live booth had the widgets FLOATING (sticky, possibly off-screen) before 2026-11-17: the layout must tile them
swaymsg '[title="^Livestream$"] floating enable, sticky enable, move absolute position 5000 36' >/dev/null
# ...and FreeShow was left FLOATING over the tiles after the 2026-12-20 login: the rebuild must tile it too
swaymsg '[title="^FreeShow$"] floating enable, resize set 1200 800, move absolute position 860 211' >/dev/null
BOOTH_WAIT_SEC=5 "$HERE/../scripts/sway-booth-layout.sh" >/dev/null 2>&1; sleep 1
check "FreeShow tile at 0, 1640 wide"            '[[ "$(rect FreeShow)" == "0 0 1640 1440 tiled" ]]'
check "Spotify tile at 1640, 860 wide"           '[[ "$(rect Spotify)" == "1640 0 860 1440 tiled" ]]'
check "Camera tile at 2500,0, 470x760"           '[[ "$(rect Camera)" == "2500 0 470 760 tiled" ]]'
check "Ops tile under Camera, 470 wide"          '[[ "$(rect Operations)" == "2500 760 470 680 tiled" ]]'
check "Livestream tile at 2970, 470 wide, full height" '[[ "$(rect Livestream)" == "2970 0 470 1440 tiled" ]]'
echo "== a widget restarts: Sway re-places the column by itself (for_window -> --widgets)"
kill "${WINPID[Camera]}"; sleep 1
start SoundboothWidgetCamera Camera; sleep 4
check "restarted Camera back at 2500,0 470x760"  '[[ "$(rect Camera)" == "2500 0 470 760 tiled" ]]'
check "FreeShow + Spotify unchanged"             '[[ "$(rect FreeShow)" == "0 0 1640 1440 tiled" && "$(rect Spotify)" == "1640 0 860 1440 tiled" ]]'
check "Livestream unchanged"                     '[[ "$(rect Livestream)" == "2970 0 470 1440 tiled" ]]'

echo "== bar Hide / Windows on a booth tile"
mkdir -p "$WORK/zshim"
printf '%s\n' '#!/bin/bash' 'for a in "$@"; do [[ $a =~ ^[0-9]+$ ]] && { echo "$a"; exit 0; }; done; exit 1' > "$WORK/zshim/zenity"
chmod +x "$WORK/zshim/zenity"
for t in FreeShow Spotify Camera; do
    swaymsg "[title=\"^$t\$\"] focus" >/dev/null
    PATH="$WORK/zshim:$PATH" "$HERE/../scripts/sway-hide-window.sh" >/dev/null 2>&1; sleep 0.3
done
all_tiled() { [[ "$(rect FreeShow)" == "0 0 1640 1440 tiled" && "$(rect Spotify)" == "1640 0 860 1440 tiled" && "$(rect Camera)" == "2500 0 470 760 tiled" && "$(rect Livestream)" == "2970 0 470 1440 tiled" ]]; }
check "Hide leaves FreeShow, Spotify and Camera in place" 'all_tiled'
swaymsg '[title="^FreeShow$"] move scratchpad' >/dev/null; swaymsg '[title="^Camera$"] move scratchpad' >/dev/null
check "(setup) both tiles really are hidden" '[[ "$(where FreeShow)" == __i3_scratch* && "$(where Camera)" == __i3_scratch* ]]'
BOOTH_WAIT_SEC=5 "$HERE/../scripts/sway-booth-layout.sh" >/dev/null 2>&1
check "layout (Super+Shift+L) brings hidden tiles back" 'all_tiled'
swaymsg '[title="^FreeShow$"] move scratchpad' >/dev/null
PATH="$WORK/zshim:$PATH" BOOTH_WAIT_SEC=5 "$HERE/../scripts/sway-recall-window.sh" >/dev/null 2>&1
check "Windows restores a hidden tile as a tile, not floating" 'all_tiled'
start other "Some Window"; swaymsg '[title="^Some Window$"] focus' >/dev/null
"$HERE/../scripts/sway-hide-window.sh" >/dev/null; sleep 0.3
check "Hide still hides other windows" '[[ "$(where "Some Window")" == __i3_scratch* ]]'
kill "${WINPID[Some Window]}"; sleep 0.5

echo "== size check and retry (a swaymsg stand-in silently drops resize commands, as seen at login 2026-12-05)"
mkdir -p "$WORK/shim"
cat > "$WORK/shim/swaymsg" <<SHIM
#!/bin/bash
if [[ "\$*" == *"resize set"* ]]; then
    n=\$(cat "$WORK/drop" 2>/dev/null || echo 0)
    (( n > 0 )) && { echo \$((n - 1)) > "$WORK/drop"; exit 0; }
fi
exec $(command -v swaymsg) "\$@"
SHIM
chmod +x "$WORK/shim/swaymsg"
layout_dropping() { echo "$1" > "$WORK/drop"; PATH="$WORK/shim:$PATH" BOOTH_WAIT_SEC=5 BOOTH_SETTLE_SEC=1 "$HERE/../scripts/sway-booth-layout.sh" >"$WORK/layout.log" 2>&1; }
booth_ok() { [[ "$(rect FreeShow)" == "0 0 1640 1440 tiled" && "$(rect Spotify)" == "1640 0 860 1440 tiled" && "$(rect Camera)" == "2500 0 470 760 tiled" && "$(rect Livestream)" == "2970 0 470 1440 tiled" ]]; }
layout_dropping 4; RC=$?
check "resizes lost once: retried, sizes correct, exit 0" '(( RC == 0 )) && booth_ok'
check "the wrong sizes and the recovery are logged" 'grep -q "wrong sizes (check 1)" "$WORK/layout.log" && grep -q "sizes correct after 1 retry" "$WORK/layout.log"'
layout_dropping 8; RC=$?
check "resizes lost twice: column rebuilt, sizes correct" '(( RC == 0 )) && booth_ok && grep -q "after 2 retry" "$WORK/layout.log"'
layout_dropping 1000; RC=$?
check "resizes never stick: exit 1 and FAILED logged" '(( RC == 1 )) && grep -q "FAILED to set the tile sizes" "$WORK/layout.log"'
layout_dropping 0

echo "== unplug output 2 (ATEM off)"
swaymsg output HEADLESS-2 unplug >/dev/null; sleep 1.5
check "output 1 untouched"          '[[ "$(outpos HEADLESS-1)" == "0 0 3440 1440" ]]'
check "output 3 did NOT shift left" '[[ "$(outpos HEADLESS-3)" == "5360 0 1920 1080" ]]'
check "output 4 did NOT shift left" '[[ "$(outpos HEADLESS-4)" == "7280 0 1920 1080" ]]'
check "Stage still on output 3"     '[[ "$(where Stage)" == "stage|HEADLESS-3|1" ]]'
check "program window still on output 4" '[[ "$(where "Soundbooth Program")" == "program|HEADLESS-4|1" ]]'
check "FreeShow main still on output 1"  '[[ "$(where FreeShow)" == "booth|HEADLESS-1|0" ]]'
check "widget column untouched by the unplug" '[[ "$(rect Camera)" == "2500 0 470 760 tiled" && "$(rect Livestream)" == "2970 0 470 1440 tiled" ]]'

echo "== re-plug output 2 (ATEM on)"
swaymsg create_output >/dev/null; sleep 1.5
check "Primary came back, fullscreen, on the returned output" '[[ "$(where Primary)" == "primary|"*"|1" ]]'
check "others still in place" '[[ "$(where Stage)" == "stage|HEADLESS-3|1" && "$(where "Soundbooth Program")" == "program|HEADLESS-4|1" ]]'

echo "== preview capture (hdmi-preview-grim.sh)"
PREV="$WORK/prev"; mkdir -p "$PREV"
env WAYLAND_DISPLAY=$WLD HDMI_PREVIEW_DIR="$PREV" HDMI_PREVIEW_PRIMARY_CONNECTOR=HEADLESS-5 \
    HDMI_PREVIEW_STAGE_CONNECTOR=HEADLESS-3 HDMI_PREVIEW_GRIM_INTERVAL_SEC=1 \
    timeout 5 "$HERE/../scripts/hdmi-preview-grim.sh" >/dev/null 2>&1
check "dp2.jpg written for the (re-plugged) Primary output" '[[ -s "$PREV/dp2.jpg" ]]'
check "dp3.jpg written for the Stage output"               '[[ -s "$PREV/dp3.jpg" ]]'
check "preview is ~640x360 (grim scale 0.3333)" '[[ "$(identify -format "%wx%h" "$PREV/dp3.jpg" 2>/dev/null)" =~ ^(639|640)x(359|360)$ ]]'
check "no half-written temp files left" '[[ -z "$(ls "$PREV" | grep tmp)" ]]'

swaymsg exit >/dev/null 2>&1
echo; if (( FAILED )); then echo "=== $FAILED failed ==="; exit 1; else echo "=== all passed ==="; fi
