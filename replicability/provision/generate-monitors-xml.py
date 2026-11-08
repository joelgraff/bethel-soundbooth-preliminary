#!/usr/bin/env python3
# GNOME FALLBACK ONLY — sway is the primary session; this file only matters if someone logs in to the Ubuntu/GNOME session (rollback path). See SYSTEM-STATE "GNOME fallback session".
"""Write ~/.config/monitors.xml with a fixed layout for every set of booth screens.

Why: Mutter picks a layout per *set of connected monitors*. DP-2 is the ATEM's
HDMI input, so powering the ATEM off removes DP-2 and Mutter switches to the
config stored for {DP-1, DP-3, DP-4} -- which used to be a 1920x1080 MIRROR with
the DP-4 TV as primary (booth monitor goes low-res, "everything zoomed in").
With no stored config at all it improvises. This file stores one config for
every subset that includes DP-1: DP-1 always 3440x1440, scale 1, primary, at
0,0; the others packed to its right in connector order (Mutter rejects gaps,
so remaining outputs shift left when one is missing). Nothing is ever mirrored.

Mutter reads this file at login; changes take effect on the next login/reboot.
Usage: generate-monitors-xml.py [OUTPUT]   (default ~/.config/monitors.xml;
"-" prints to stdout). An existing file is backed up next to it first.
"""
import itertools
import shutil
import sys
import time
from pathlib import Path
from xml.sax.saxutils import escape

# connector, vendor, product, serial, width, height, rate (from Mutter's
# GetCurrentState, 2026-10-08)
BOOTH = ("DP-1", "SAM", "S34CG50", "HNBYC04709", 3440, 1440, "59.973")
OTHERS = [
    ("DP-2", "HXA", "BMD HDMI", "0x00000001", 1920, 1080, "60.000"),     # ATEM HDMI in (FreeShow Primary)
    ("DP-3", "LKV", "HDbitT", "39904977019", 1920, 1080, "60.000"),      # Stage extender
    ("DP-4", "SII", "HDMI TV", "0x00000001", 1920, 1080, "60.000"),      # program TV extender
]


def logical(mon, x, primary):
    conn, vendor, product, serial, w, h, rate = mon
    return f"""    <logicalmonitor>
      <x>{x}</x>
      <y>0</y>
      <scale>1</scale>{"\n      <primary>yes</primary>" if primary else ""}
      <monitor>
        <monitorspec>
          <connector>{conn}</connector>
          <vendor>{escape(vendor)}</vendor>
          <product>{escape(product)}</product>
          <serial>{escape(serial)}</serial>
        </monitorspec>
        <mode>
          <width>{w}</width>
          <height>{h}</height>
          <rate>{rate}</rate>
        </mode>
      </monitor>
    </logicalmonitor>
"""


def build() -> str:
    out = ['<monitors version="2">\n']
    for n in range(len(OTHERS), -1, -1):
        for subset in itertools.combinations(OTHERS, n):
            out.append("  <configuration>\n")
            out.append(logical(BOOTH, 0, True))
            x = BOOTH[4]
            for mon in subset:
                out.append(logical(mon, x, False))
                x += mon[4]
            out.append("  </configuration>\n")
    out.append("</monitors>\n")
    return "".join(out)


def main() -> None:
    target = sys.argv[1] if len(sys.argv) > 1 else str(Path.home() / ".config" / "monitors.xml")
    xml = build()
    if target == "-":
        sys.stdout.write(xml)
        return
    path = Path(target)
    if path.exists():
        backup = path.with_name(f"{path.name}.bak-{time.strftime('%Y%m%d-%H%M%S')}")
        shutil.copy2(path, backup)
        print(f"backed up {path} -> {backup}")
    path.write_text(xml)
    print(f"wrote {path} ({xml.count('<configuration>')} configurations)")


if __name__ == "__main__":
    main()
