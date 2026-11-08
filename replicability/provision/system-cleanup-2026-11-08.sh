#!/bin/bash
# System-level cleanup from docs/system-analysis-2026-11-08.md (operator-approved 2026-11-08).
# Needs root. DRY RUN by default — prints what it would do. Apply with:
#     sudo bash replicability/provision/system-cleanup-2026-11-08.sh --apply
# Safe to re-run (each step is idempotent). Do NOT run during a service: it restarts nothing in
# the AV pipeline, but snap/docker removal and apt work load the disk/CPU.
#
#  1. Service-day protection: snap auto-refresh only Mon-Fri 02:00-04:00; unattended-upgrades only
#     Mon-Sat 03:00 (never Sunday morning).
#  2. Open WebUI (Docker container) + the docker snap — operator: "get rid of it". Aborts the docker
#     removal if any container other than open-webui exists.
#  3. Bitfocus Companion — operator: not used. Stop/disable, remove /opt/companion*, the companionpi
#     source and its udev rule.
#  4. Idle system services (disable, reversible with `systemctl enable --now`): libvirt (no VMs),
#     Samba (no shares, was listening on 0.0.0.0:139/445), CUPS (no printers), ModemManager (no modem).
#  5. Disk: unused snaps (dragon, snap-store, + kf6/lxqt runtimes if nothing else needs them), keep
#     only 2 snap revisions, cap journald at 300M, purge leftover 'rc' package configs, apt clean.
#     Firefox is kept as the fallback browser; Java is left alone (consumer unknown).
set -uo pipefail
# `cmd | grep -q` under `set -o pipefail` is racy: grep exits at its first match, cmd gets SIGPIPE,
# and pipefail turns FOUND into not-found (measured 2026-11-08: 293/2000 with `ss | grep -q`).
# pipe_has drains the whole input first, then greps it — same flags/semantics as grep.
pipe_has() { local _in; _in=$(cat); grep "$@" <<< "$_in"; }

APPLY=0
[[ "${1:-}" == "--apply" ]] && APPLY=1
if (( APPLY )) && [[ $EUID -ne 0 ]]; then echo "Run with sudo for --apply" >&2; exit 1; fi

run() { if (( APPLY )); then echo "+ $*"; "$@" || echo "  (non-fatal: exit $?)"; else echo "[dry-run] $*"; fi; }
section() { echo; echo "=== $* ==="; }
have_unit() { systemctl list-unit-files "$1" --no-legend 2>/dev/null | pipe_has -q .; }

section "1. Service-day protection"
run snap set system refresh.timer=mon-fri,02:00-04:00
DROPIN=/etc/systemd/system/apt-daily-upgrade.timer.d/soundbooth-no-sunday.conf
if (( APPLY )); then
    mkdir -p "$(dirname "$DROPIN")"
    printf '[Timer]\n# Soundbooth: never upgrade packages on a service morning (2026-11-08).\nOnCalendar=\nOnCalendar=Mon..Sat *-*-* 03:00\nRandomizedDelaySec=30m\n' > "$DROPIN"
    echo "+ wrote $DROPIN"; systemctl daemon-reload; systemctl restart apt-daily-upgrade.timer
else
    echo "[dry-run] write $DROPIN (OnCalendar=Mon..Sat 03:00)"
fi

section "2. Open WebUI + docker"
if snap list docker >/dev/null 2>&1; then
    others=$(/snap/bin/docker ps -a --format '{{.Names}} {{.Image}}' 2>/dev/null | grep -v -i 'open-webui' || true)
    echo "containers: $(/snap/bin/docker ps -a --format '{{.Names}}({{.Image}})' 2>/dev/null | tr '\n' ' ')"
    if [[ -n "$others" ]]; then
        echo "!! other containers exist — NOT removing docker. Remove open-webui only:"
        for c in $(/snap/bin/docker ps -a --format '{{.Names}} {{.Image}}' | awk 'tolower($0) ~ /open-webui/ {print $1}'); do
            run /snap/bin/docker rm -f "$c"
        done
    else
        run snap remove --purge docker   # removes containers, images and volumes with it
    fi
else
    echo "docker snap not installed — skip"
fi

section "3. Bitfocus Companion"
if have_unit companion.service; then
    run systemctl disable --now companion.service
    run rm -f /etc/systemd/system/companion.service
fi
for p in /opt/companion /opt/companion-module-dev /usr/local/src/companionpi /etc/udev/rules.d/50-companion.rules; do
    [[ -e "$p" ]] && run rm -rf "$p"
done
(( APPLY )) && { systemctl daemon-reload; udevadm control --reload-rules; }

section "4. Idle system services"
for u in libvirtd.service libvirtd.socket libvirtd-ro.socket libvirtd-admin.socket \
         virtlockd.service virtlockd.socket virtlogd.service virtlogd.socket \
         smbd.service nmbd.service \
         cups.service cups.socket cups.path cups-browsed.service \
         ModemManager.service; do
    have_unit "$u" && run systemctl disable --now "$u"
done
if (( APPLY )) && command -v virsh >/dev/null; then
    virsh net-autostart default --disable 2>/dev/null; virsh net-destroy default 2>/dev/null || true
fi

section "5. Disk"
for s in dragon snap-store; do snap list "$s" >/dev/null 2>&1 && run snap remove --purge "$s"; done
for s in kf6-core24 lxqt-support-core24; do   # runtimes: only if no remaining snap uses them
    if snap list "$s" >/dev/null 2>&1; then
        users=$(snap connections 2>/dev/null | awk -v s="$s" '$3 ~ "^"s":" {print $2}' | cut -d: -f1 | sort -u | tr '\n' ' ')
        if [[ -z "$users" ]]; then run snap remove --purge "$s"; else echo "keep $s (used by: $users)"; fi
    fi
done
run snap set system refresh.retain=2
if (( APPLY )); then   # drop disabled (old) snap revisions now
    snap list --all | awk '/disabled/ {print $1, $3}' | while read -r n r; do snap remove "$n" --revision="$r"; done
else
    echo "[dry-run] remove disabled snap revisions: $(snap list --all | awk '/disabled/ {printf "%s(%s) ", $1, $3}')"
fi
JD=/etc/systemd/journald.conf.d/soundbooth.conf
if (( APPLY )); then
    mkdir -p "$(dirname "$JD")"; printf '[Journal]\nSystemMaxUse=300M\n' > "$JD"
    systemctl restart systemd-journald; journalctl --vacuum-size=300M
else
    echo "[dry-run] write $JD (SystemMaxUse=300M) + journalctl --vacuum-size=300M"
fi
rc=$(dpkg -l | awk '/^rc/ {print $2}' | tr '\n' ' ')
[[ -n "$rc" ]] && run apt-get purge -y $rc
run apt-get clean

section "Result"
df -h / | tail -1
echo "Done ($( ((APPLY)) && echo applied || echo dry-run ))."
