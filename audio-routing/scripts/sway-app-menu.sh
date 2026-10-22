#!/bin/bash
# Mouse-driven application launcher for Sway (no keyboard needed): lists installed desktop apps in a
# zenity window and starts the one picked. Bound to the bar's "Apps" button and Super+D.
set -u
declare -A EXEC_OF
rows=()
while IFS=$'\t' read -r name id; do
    rows+=("$name" "$id")
done < <(
    python3 -I - <<'PY'
import configparser, glob, os
seen = {}
dirs = ["/usr/share/applications", os.path.expanduser("~/.local/share/applications"),
        "/var/lib/snapd/desktop/applications"]
for d in dirs:
    for p in glob.glob(d + "/*.desktop"):
        c = configparser.RawConfigParser(strict=False, interpolation=None)
        c.optionxform = str
        try:
            c.read(p, encoding="utf-8")
            e = c["Desktop Entry"]
        except Exception:
            continue
        if e.get("Type") != "Application" or e.get("NoDisplay") == "true" or e.get("Hidden") == "true":
            continue
        seen[os.path.basename(p)] = e.get("Name", os.path.basename(p))
for k, v in sorted(seen.items(), key=lambda kv: kv[1].lower()):
    print(f"{v}\t{k}")
PY
)
choice=$(zenity --list --title="Applications" --width=420 --height=600 \
    --column="Application" --column="id" --hide-column=2 --print-column=2 "${rows[@]}") || exit 0
[[ -n "$choice" ]] && exec gtk-launch "$choice"
