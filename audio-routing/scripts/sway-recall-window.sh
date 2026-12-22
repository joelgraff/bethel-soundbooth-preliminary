#!/bin/bash
# Bar "Windows" button: pick a hidden (scratchpad) window and bring it back.
export SWAYSOCK="${SWAYSOCK:-$(ls /run/user/"$(id -u)"/sway-ipc.*.sock 2>/dev/null | head -1)}"
mapfile -t rows < <(swaymsg -t get_tree -r | python3 -I -c '
import json, sys
def walk(n, hid=False):
    if n.get("name") == "__i3_scratch": hid = True
    if hid and n.get("pid") and n.get("type") in ("con", "floating_con"):
        app = n.get("app_id") or n.get("window_properties", {}).get("class", "")
        print(str(n["id"]) + "\t" + app + ": " + n.get("name", ""))
    for c in n.get("nodes", []) + n.get("floating_nodes", []): walk(c, hid)
walk(json.load(sys.stdin))')
if (( ${#rows[@]} == 0 )); then
    zenity --info --title="Windows" --text="No hidden windows." --width=260
    exit 0
fi
args=()
for r in "${rows[@]}"; do args+=("${r%%$'\t'*}" "${r#*$'\t'}"); done
id=$(zenity --list --title="Hidden windows" --width=520 --height=360 \
    --column=id --column="Window" --hide-column=1 --print-column=1 "${args[@]}") || exit 0
[[ -n "$id" ]] || exit 0
# A booth tile comes back as a tile (the layout script un-hides it), not floating over the others.
for r in "${rows[@]}"; do
    [[ "${r%%$'\t'*}" == "$id" ]] || continue
    case "${r#*$'\t'}" in
        "freeshow: FreeShow"|[Ss]potify:*|SoundboothWidgetCamera:*|SoundboothWidgetOps:*|SoundboothWidgetLivestream:*)
            exec "$(dirname "${BASH_SOURCE[0]}")/sway-booth-layout.sh" ;;
    esac
done
swaymsg "[con_id=$id] scratchpad show" >/dev/null
