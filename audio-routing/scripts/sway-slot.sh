#!/bin/bash
# Booth app switcher. DP-1 has three slots; each has a BASE app (the tiled/always-there layout) and
# OVERLAY apps that float over it, one at a time per slot:
#
#   LEFT   (x 0..1640)      base FreeShow   overlays: web, terminal, podcast (sermon podcast wizard)
#   MIDDLE (x 1640..2500)   base Spotify    overlays: claude
#   RIGHT  (x 2512..3440)   base panels     overlays: files   (panels = camera/livestream/ops widgets)
#
# Super+1..7, Super+P / the bar's app buttons call this:
#   1 freeshow  2 spotify  3 panels  4 claude  5 web  6 terminal  7 files  P podcast
#
#   sway-slot.sh <app>            show <app> in its slot (hides the other overlays of that slot;
#                                 a base app just uncovers the base)
#   sway-slot.sh <app> --park     (login) take <app> out of the tiled layout and hide it, launch if needed
set -u
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
[[ -n "$SWAYSOCK" ]] || { echo "sway-slot: not in a Sway session" >&2; exit 1; }
APP="${1:-}"; MODE="${2:-}"

#            slot    X     Y   W     H     kind
declare -A SLOT=( [freeshow]=left [web]=left [terminal]=left [podcast]=left [spotify]=mid [claude]=mid [panels]=right [files]=right )
declare -A GEOM=( [left]="0 36 1640 1404" [mid]="1640 36 860 1404" [right]="2500 36 940 1404" )
declare -A BASE=( [freeshow]=1 [spotify]=1 [panels]=1 )
declare -A LAUNCH=(
    [web]="vivaldi-stable"
    [terminal]="foot -o resize-by-cells=no -o font=monospace:size=16"
    [files]="nautilus --new-window $HOME"
    [podcast]="$HOME/bin/start-widget-panel.sh podcast"
    [claude]="foot -o resize-by-cells=no --app-id org.soundbooth.Claude --title Claude bash -lc 'cd ~/soundbooth-project && exec claude'"
)
[[ -n "${SLOT[$APP]:-}" ]] || { echo "usage: sway-slot.sh freeshow|spotify|panels|claude|web|terminal|files|podcast [--park]" >&2; exit 2; }

# "<app> <con_id> <floating 0/1> <in_scratchpad 0/1>" for every app that has a window.
windows() {
    swaymsg -t get_tree -r | python3 -I -c '
import json, re, sys
def which(n):
    app = n.get("app_id") or ""; cls = n.get("window_properties", {}).get("class", ""); title = n.get("name") or ""
    if app == "org.soundbooth.Claude" or ("terminal" in app.lower() and re.search(r"Claude|Project status|[✳-✿◐-◓⠐-⣿]", title)): return "claude"
    if (app == "freeshow" or cls == "freeshow") and title == "FreeShow": return "freeshow"
    if app.lower() == "spotify" or cls.lower() == "spotify": return "spotify"
    if cls == "SoundboothWidgetPodcast": return "podcast"
    if app == "vivaldi-stable": return "web"
    if app == "foot": return "terminal"
    if app == "org.gnome.Nautilus": return "files"
    if cls in ("SoundboothWidgetCamera", "SoundboothWidgetLivestream", "SoundboothWidgetOps"): return "panels"
def walk(n, scratch, seen):
    scratch = scratch or n.get("name") == "__i3_scratch"
    if n.get("pid") and n.get("type") in ("con", "floating_con"):
        a = which(n)
        if a and (a == "panels" or a not in seen):
            seen.add(a); print(a, n["id"], int(n["type"] == "floating_con"), int(scratch))
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c, scratch, seen)
walk(json.load(sys.stdin), False, set())'
}
geom() { read -r X Y W H <<<"${GEOM[$1]}"; }
place() { geom "${SLOT[$APP]}"; echo "resize set $W px $H px, move absolute position $X px $Y px"; }

# Park/overlay a window that is still tiled: float it first.
declare -A ID FLOAT SCR
refresh() { ID=(); FLOAT=(); SCR=(); local a i f s
    while read -r a i f s; do [[ "$a" == panels ]] && continue; ID[$a]=$i; FLOAT[$a]=$f; SCR[$a]=$s; done < <(windows); }
refresh

swaymsg workspace booth >/dev/null 2>&1

# Launch an overlay app that is not running yet.
if [[ -z "${BASE[$APP]:-}" && -z "${ID[$APP]:-}" ]]; then
    for _ in $(seq 1 40); do refresh; [[ -n "${ID[$APP]:-}" ]] && break
        [[ "$MODE" == --park ]] && { sleep 0.5; continue; }
        [[ -z "${launched:-}" ]] && { nohup bash -c "${LAUNCH[$APP]}" >/dev/null 2>&1 & launched=1; }
        sleep 0.5; done
    [[ -n "${ID[$APP]:-}" ]] || { [[ "$MODE" == --park ]] && exit 0; echo "sway-slot: $APP window never appeared" >&2; exit 1; }
fi

if [[ "$MODE" == --park ]]; then
    if [[ -n "${ID[$APP]:-}" && "${FLOAT[$APP]}" == 0 ]]; then
        read -r X Y W H <<<"${GEOM[${SLOT[$APP]}]}"
        swaymsg "[con_id=${ID[$APP]}] floating enable, resize set $W px $H px, move absolute position $X px $Y px, move scratchpad" >/dev/null
    elif [[ -n "${ID[$APP]:-}" && "${SCR[$APP]}" == 0 ]]; then
        swaymsg "[con_id=${ID[$APP]}] move scratchpad" >/dev/null
    fi
    exit 0
fi

# Hide the other overlays of this slot.
for a in "${!SLOT[@]}"; do
    [[ "$a" == "$APP" || "${SLOT[$a]}" != "${SLOT[$APP]}" || -n "${BASE[$a]:-}" ]] && continue
    [[ -n "${ID[$a]:-}" && "${SCR[$a]}" == 0 ]] || continue
    if [[ "${FLOAT[$a]}" == 0 ]]; then
        read -r X Y W H <<<"${GEOM[${SLOT[$a]}]}"
        swaymsg "[con_id=${ID[$a]}] floating enable, resize set $W px $H px, move absolute position $X px $Y px, move scratchpad" >/dev/null
    else swaymsg "[con_id=${ID[$a]}] move scratchpad" >/dev/null; fi
done

if [[ -n "${BASE[$APP]:-}" ]]; then
    [[ "$APP" != panels && -n "${ID[$APP]:-}" ]] && swaymsg "[con_id=${ID[$APP]}] focus" >/dev/null
    exit 0
fi

# Show the overlay: out of the scratchpad (or floated from a tile) into its slot, on top.
read -r X Y W H <<<"${GEOM[${SLOT[$APP]}]}"
if [[ "${SCR[$APP]}" == 1 ]]; then
    swaymsg "[con_id=${ID[$APP]}] scratchpad show, resize set $W px $H px, move absolute position $X px $Y px" >/dev/null
else
    swaymsg "[con_id=${ID[$APP]}] floating enable, resize set $W px $H px, move absolute position $X px $Y px, focus" >/dev/null
fi
