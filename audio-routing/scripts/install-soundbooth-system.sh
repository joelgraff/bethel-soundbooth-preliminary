#!/usr/bin/env bash
# Install this repo onto the booth PC: scripts -> ~/bin, systemd --user units ->
# ~/.config/systemd/user, then enable exactly the set that should run.
#
# WHY THIS EXISTS
# Reproducibility on a fresh rebuild is a requirement, not a nice-to-have, and it
# used to depend on a prose checklist in REBUILD.md that had already drifted:
#   * `enable`-created .wants symlinks do NOT exist on a fresh machine, so units
#     wired only that way (the dashboard, HDMI previews, camera management,
#     ffmpeg-capture-watch) were never enabled by the documented flow;
#   * qpwgraph.service, virtual-sinks-loaded.target and ardour.service existed only
#     on the live box and were not in git at all, so a rebuild could not start them
#     even though soundbooth.target names the first two in its Wants=.
# A script that can also *verify* (--check) is the only version of this that stays
# honest, because it is runnable against the live machine any time.
#
# Usage:
#   install-soundbooth-system.sh            install + enable
#   install-soundbooth-system.sh --check    report drift, change nothing (exit 1 if any)
#   install-soundbooth-system.sh --no-enable  copy files only
#   install-soundbooth-system.sh --skip-lineout-test  install even if the line-out test fails
#                                                    (only with a reason; board ch 21 loses speech)
#
# Before installing anything it runs audio-routing/tests/lineout-mono-test.sh (~7 s, a private
# PipeWire; safe live). If the FOH line-out would not carry the mono sum board ch 21 needs, nothing is
# installed: that path broke silently once on a PipeWire upgrade (2026-10-04 -> 2026-11-22).
#
# Safe to re-run. Never starts or stops anything: enabling only affects the next
# boot, so running this mid-service cannot interrupt a live stream.

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BIN="${HOME}/bin"
UNITS="${HOME}/.config/systemd/user"

CHECK=0
ENABLE=1
SKIP_LINEOUT_TEST=0
for a in "$@"; do
    case "$a" in
        --check)     CHECK=1 ;;
        --no-enable) ENABLE=0 ;;
        --skip-lineout-test) SKIP_LINEOUT_TEST=1 ;;
        -h|--help)   sed -n '2,29p' "$0" | sed 's/^# \?//'; exit 0 ;;
        *) echo "ERROR: unknown argument '$a'" >&2; exit 2 ;;
    esac
done

if (( !CHECK && !SKIP_LINEOUT_TEST )); then
    echo "== line-out mono test (board ch 21) =="
    lo_out=$(bash "$REPO/audio-routing/tests/lineout-mono-test.sh" 2>&1); lo_rc=$?
    echo "$lo_out" | grep -E '^(PASS|FAIL|CANNOT|SKIP|ch 21|libpipewire)' | sed 's/^/  /'
    if (( lo_rc == 1 )); then
        echo "ABORTED: nothing installed. The line-out would not carry speech to board ch 21." >&2
        echo "  Details: bash audio-routing/tests/lineout-mono-test.sh --keep" >&2
        exit 1
    elif (( lo_rc != 0 )); then
        echo "  WARNING: line-out test could not run (rc $lo_rc); installing anyway" >&2
    fi
fi

DRIFT=0
note()  { echo "  $*"; }
drift() { echo "  DRIFT: $*"; DRIFT=1; }

# The [Install] WantedBy= target(s) an installed unit file currently
# declares, space-separated (comment lines are not matched — field 1 after
# splitting on "=" is "# WantedBy", not "WantedBy").
installed_wanted_by() {
    local unit_path="$1"
    [[ -f "$unit_path" ]] || return 0
    awk -F= '/^\[Install\]/{f=1; next} /^\[/{f=0} f && $1=="WantedBy"{ $1=""; print substr($0,2) }' "$unit_path"
}

# True if a unit's actual enable symlink(s) under ~/.config/systemd/user/*.wants/
# match exactly what its installed file's WantedBy= currently declares — no
# missing symlink, and no stale one left over from a WantedBy= that used to be
# different. `systemctl show -p UnitFileState` alone can't tell these apart: it
# reports "enabled" as long as ANY [Install] symlink exists for the unit,
# regardless of which target it's under. That gap let
# ffmpeg-capture-watch.service ship a fixed ordering-cycle bug (its WantedBy=
# changed from graphical-session.target to soundbooth.target) while the live
# machine kept running on the old graphical-session.target.wants/ symlink —
# `systemctl enable` was skipped because UnitFileState already read "enabled",
# so the new symlink was never created and the cycle stayed live (2026-09-13).
# (Deliberately not using `systemctl show -p WantedBy`: that property also
# includes any OTHER unit's own Wants= line naming this unit — e.g.
# soundbooth.target's static Wants= — which is a separate, legitimate
# mechanism this repo uses alongside [Install] and must not be flagged as
# drift. Comparing actual .wants/ symlinks against the file's own [Install]
# section avoids conflating the two.)
enablement_in_sync() {  # unit installed_unit_path
    local u="$1" path="$2" wanted target
    wanted="$(installed_wanted_by "$path")"
    [[ -z "$wanted" ]] && return 0   # no [Install] section — nothing to check
    for target in $wanted; do
        [[ -L "${UNITS}/${target}.wants/${u}" ]] || return 1
    done
    local d name found
    for d in "${UNITS}"/*.wants; do
        [[ -L "${d}/${u}" ]] || continue
        name="$(basename "$d")"; name="${name%.wants}"
        found=0
        for target in $wanted; do [[ "$name" == "$target" ]] && found=1; done
        (( found )) || return 1   # symlink under a target no longer in WantedBy=
    done
    return 0
}

# Scripts that live outside audio-routing/scripts, or install under a different
# name than their source file. "source::installed-name".
EXTRA_SCRIPTS=(
    "replicability/provision/backup-configs.sh::soundbooth-backup-configs.sh"
    "replicability/provision/restore-configs.sh::soundbooth-restore-configs.sh"
    "audio-routing/tests/smoke-health.sh::smoke-health.sh"
    # run by lineout-selftest.timer (boot + nightly) with --installed
    "audio-routing/tests/lineout-mono-test.sh::lineout-mono-test.sh"
    # av-sync-calibrate.py is invoked as `av-sync-calibrate` (SYSTEM-STATE, health
    # output and the dashboard's CALIBRATE_SCRIPT all reference both spellings).
    "audio-routing/scripts/av-sync-calibrate.py::av-sync-calibrate"
)

# Repo scripts NOT installed to ~/bin: run from the repo, one-time helpers.
SKIP_SCRIPTS=( install-soundbooth-system.sh facebook-setup-token.sh )

# Units to enable. Each unit's own [Install] WantedBy decides where the symlink
# lands, so this is just the list — not a target mapping.
ENABLE_UNITS=(
    soundbooth.target
    virtual-audio.service
    ensure-audio-routes.service
    lineout-fallback.service
    lineout-selftest.timer           # boot + nightly: line-out still carries speech to ch 21 (2026-11-22)
    ffmpeg-capture.service
    ffmpeg-capture-watch.service
    ffmpeg-display.service
    ffmpeg-display-guard.service
    ffplay-audio-guard.service
    spotify-volume-guard.service
    display-layout-guard.service     # GNOME fallback session only (ConditionEnvironment); inactive under sway
    ffmpeg-srt-watch.service
    livestream-camera-watch.service
    wan-watch.service                # internet diagnostics when the stream fails (idle otherwise; 2026-12-20)
    freeshow-gpu-watch.service       # records context when FreeShow's GPU process exits (2026-11-17)
    booth-alert-watch.service        # phone alerts (ntfy) for stream / internet / capture events
    booth-preflight.timer            # pre-service ready/not-ready phone check, keyed to the schedule
    facebook-live-watch.timer        # Page live on Facebook ~15 min after start + Page token check (needs facebook.conf)
    livestream-autostart.timer
    stream-metrics-housekeeping.timer
    backup-to-nas.timer              # weekly config backup copied to the church NAS (2026-12-27)
    hdmi-preview.service             # GNOME fallback session only (ConditionEnvironment); sway uses hdmi-preview-grim
    hdmi-preview-dp4.service
    hdmi-preview-livestream.service
    soundbooth-dashboard.service
    hdmi-preview-grim.service
    podcast-slide-listener.service   # sermon podcast: logs FreeShow slide changes (RemoteShow, listen only)
    podcast-pdf-grab.path            # sermon podcast: copy each PDF FreeShow imports (title source)
    podcast-prep.timer               # sermon podcast: prepare finished recordings (after the stream only)
)
# claude-remote.service is installed but NOT enabled by default: it runs an always-on,
# internet-reachable Claude agent — the operator opts in with
# `systemctl --user enable --now claude-remote` (docs/claude-remote-continuity.md).

# Units that must exist but must NOT be enabled. Each has a reason; the check
# below is a real assertion, because getting these wrong is silently expensive.
#   ffmpeg-srt-relay.service  — enabling it streams to Subsplash at EVERY boot
#   ardour.service            — manual only (systemctl --user start ardour)
#   virtual-sinks-loaded.target — ordering anchor, pulled in via Requires=
#   (camera-management / CMP units removed 2026-11-17: the camera widget replaced CMP)
MUST_NOT_ENABLE=( ffmpeg-srt-relay.service ardour.service virtual-sinks-loaded.target )

install_file() {  # src dst mode
    local src="$1" dst="$2" mode="$3"
    if [[ ! -f "$src" ]]; then drift "missing in repo: ${src#$REPO/}"; return; fi
    if [[ ! -f "$dst" ]]; then
        if (( CHECK )); then drift "not installed: ${dst/#$HOME/\~}"; else
            install -D -m "$mode" "$src" "$dst"; note "installed ${dst/#$HOME/\~}"; fi
    elif ! diff -q "$src" "$dst" >/dev/null 2>&1; then
        if (( CHECK )); then drift "differs from repo: ${dst/#$HOME/\~}"; else
            install -D -m "$mode" "$src" "$dst"; note "updated ${dst/#$HOME/\~}"; fi
    fi
}

echo "== scripts -> ${BIN/#$HOME/\~} =="
(( CHECK )) || mkdir -p "$BIN"
for f in "$REPO"/audio-routing/scripts/*.sh "$REPO"/audio-routing/scripts/*.py; do
    [[ -f "$f" ]] || continue
    b="$(basename "$f")"
    skip=0; for s in "${SKIP_SCRIPTS[@]}"; do [[ "$b" == "$s" ]] && skip=1; done
    (( skip )) && continue
    install_file "$f" "$BIN/$b" 0755
done
for pair in "${EXTRA_SCRIPTS[@]}"; do
    install_file "$REPO/${pair%%::*}" "$BIN/${pair##*::}" 0755
done

echo "== units -> ${UNITS/#$HOME/\~} =="
(( CHECK )) || mkdir -p "$UNITS"
for f in "$REPO"/audio-routing/systemd/*.service "$REPO"/audio-routing/systemd/*.target \
         "$REPO"/audio-routing/systemd/*.timer "$REPO"/audio-routing/systemd/*.path \
         "$REPO"/dashboard/systemd/*.service; do
    [[ -f "$f" ]] || continue
    install_file "$f" "$UNITS/$(basename "$f")" 0644
done
# Drop-in stored flat in the repo as "<unit>.d-<name>.conf" -> "<unit>.d/<name>.conf".
for f in "$REPO"/audio-routing/systemd/*.service.d-*.conf; do
    [[ -f "$f" ]] || continue
    b="$(basename "$f")"
    install_file "$f" "${UNITS}/${b%%.d-*}.d/${b#*.d-}" 0644
done

# WirePlumber 0.5 config (SPA-JSON). Copy only: a running wireplumber reads these at
# start, so they take effect on the next boot/restart — this script never restarts it
# (a restart mid-service drops ffplay's audio onto Mixer/FOH). The old 0.4 Lua rules
# in main.lua.d/ are silently ignored by 0.5 and must not be reinstalled.
WP_CONF="${HOME}/.config/wireplumber/wireplumber.conf.d"
echo "== wireplumber -> ${WP_CONF/#$HOME/\~} =="
for f in "$REPO"/audio-routing/wireplumber/*.conf; do
    [[ -f "$f" ]] || continue
    install_file "$f" "$WP_CONF/$(basename "$f")" 0644
done
for f in "${HOME}"/.config/wireplumber/main.lua.d/*.lua; do
    [[ -f "$f" ]] && drift "stale WirePlumber 0.4 Lua rule (ignored by 0.5): ${f/#$HOME/\~} — port or remove it"
done

echo "== sway config -> ~/.config/sway =="
install_file "$REPO/audio-routing/sway/config" "$HOME/.config/sway/config" 0644
install_file "$REPO/audio-routing/sway/90-sway-cursor.conf" "$HOME/.config/environment.d/90-sway-cursor.conf" 0644

# ATEM record-to-disk control library (atem-record.py), in a private venv (no root needed).
echo "== atem venv -> ~/.local/share/soundbooth/atem-venv =="
ATEM_VENV="$HOME/.local/share/soundbooth/atem-venv"
ATEM_REQ="$REPO/audio-routing/atem/requirements.txt"
if [[ ! -x "$ATEM_VENV/bin/python" ]] || ! diff -q <("$ATEM_VENV/bin/pip" freeze 2>/dev/null | grep -i -E '^(pyatem|pyusb)==' | sort -f) <(sort -f "$ATEM_REQ") >/dev/null; then
    if (( CHECK )); then drift "atem venv missing or differs from audio-routing/atem/requirements.txt"; else
        python3 -m venv "$ATEM_VENV" && "$ATEM_VENV/bin/pip" install -q -r "$ATEM_REQ" && note "atem venv ready"; fi
fi

# Dashboard backend venv: soundbooth-dashboard.service runs dashboard/backend/.venv/bin/python, and a
# fresh clone has no .venv (gitignored), so a rebuild left the dashboard unable to start.
# `python -m pip`, not `.venv/bin/pip`: the live venv was renamed from .venv-new and its pip script's
# shebang still points at the old path. Never recreates an existing venv (the dashboard may be running
# from it); a mismatch only installs the lock on top.
echo "== dashboard venv -> dashboard/backend/.venv =="
DASH_VENV="$REPO/dashboard/backend/.venv"
DASH_LOCK="$REPO/dashboard/backend/requirements.lock"
if [[ ! -x "$DASH_VENV/bin/python" ]] || ! diff -q <("$DASH_VENV/bin/python" -m pip freeze 2>/dev/null | sort -f) <(grep -v -E '^\s*(#|$)' "$DASH_LOCK" | sort -f) >/dev/null; then
    if (( CHECK )); then drift "dashboard venv missing or differs from dashboard/backend/requirements.lock"; else
        [[ -x "$DASH_VENV/bin/python" ]] || python3 -m venv "$DASH_VENV"
        "$DASH_VENV/bin/python" -m pip install -q -r "$DASH_LOCK" && note "dashboard venv ready"; fi
fi

if (( ENABLE )); then
    echo "== enable =="
    (( CHECK )) || systemctl --user daemon-reload
    for u in "${ENABLE_UNITS[@]}"; do
        state="$(systemctl --user show -p UnitFileState --value "$u" 2>/dev/null)"
        if [[ "$state" == "enabled" ]] && enablement_in_sync "$u" "${UNITS}/${u}"; then continue; fi
        if (( CHECK )); then
            if [[ "$state" != "enabled" ]]; then
                drift "not enabled: $u (${state:-missing})"
            else
                drift "enabled via a stale symlink, not this unit's current WantedBy=: $u"
            fi
        else
            # disable first so a stale symlink from a prior WantedBy= is removed,
            # then enable fresh against the just-installed unit file — plain
            # `enable` alone is a no-op once UnitFileState already says "enabled".
            systemctl --user disable "$u" >/dev/null 2>&1
            systemctl --user enable "$u" >/dev/null 2>&1 \
                && note "enabled $u" || drift "could not enable $u"
        fi
    done
    # Assertion, not a courtesy: a boot-enabled relay means every boot goes live.
    for u in "${MUST_NOT_ENABLE[@]}"; do
        state="$(systemctl --user show -p UnitFileState --value "$u" 2>/dev/null)"
        if [[ "$state" == "enabled" ]]; then
            drift "$u is ENABLED and must not be — run: systemctl --user disable $u"
        fi
    done
fi

echo
if (( DRIFT )); then
    if (( CHECK )); then
        echo "Drift found — re-run without --check to fix."
    else
        echo "Finished with problems above."
    fi
    exit 1
fi
(( CHECK )) && echo "In sync: installed state matches the repo." \
            || echo "Install complete. Nothing was started or stopped."
exit 0
