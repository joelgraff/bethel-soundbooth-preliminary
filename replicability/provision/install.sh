#!/bin/bash
# soundbooth-project/replicability/provision/install.sh
#
# Basic installer for the soundbooth rig from a fresh Ubuntu desktop.
# Run as the target user after minimal OS install.
#
#   cd soundbooth-project/replicability/provision
#   ./install.sh
#
# This is the seed of the "soundbooth-setup" system.
# It will grow to support source/sink discovery and declarative config.

set -euo pipefail
# `cmd | grep -q` under `set -o pipefail` is racy: grep exits at its first match, cmd gets SIGPIPE,
# and pipefail turns FOUND into not-found (measured 2026-11-08: 293/2000 with `ss | grep -q`).
# pipe_has drains the whole input first, then greps it — same flags/semantics as grep.
pipe_has() { local _in; _in=$(cat); grep "$@" <<< "$_in"; }

echo "=== Soundbooth Rig Provisioner ==="
echo "Working from: $(pwd)"

# 1. Packages
if [[ -f apt-packages.txt ]]; then
    echo "Installing apt packages from list (this may take a while)..."
    sudo apt update
    mapfile -t PKGS < <(grep -v -E '^\s*(#|$)' apt-packages.txt)
    # One apt call is fastest, but a single unavailable name (a third-party source not added yet,
    # FreeShow's hand-installed .deb) fails the whole call; then fall back to one at a time and list
    # what didn't install.
    if ! sudo apt install -y "${PKGS[@]}"; then
        FAILED=()
        for p in "${PKGS[@]}"; do sudo apt install -y "$p" >/dev/null 2>&1 || FAILED+=("$p"); done
        (( ${#FAILED[@]} )) && echo "NOT installed (add their apt source / .deb, then re-run): ${FAILED[*]}"
    fi
else
    echo "No apt-packages.txt found, skipping."
fi

if [[ -f snap-packages.txt ]]; then
    echo "Installing snaps..."
    while read -r snapname; do
        case "$snapname" in
            bare|core*|snapd|snapd-desktop-integration|gtk-common-themes|gnome-*-2404|mesa-2404|kf6-core24|lxqt-support-core24)
                echo "  (base/core) skipping $snapname"
                ;;
            *)
                echo "  snap install $snapname"
                sudo snap install "$snapname" || true
                ;;
        esac
    done < snap-packages.txt
fi

# 2. Create user dirs if missing (example)
mkdir -p "$HOME/bin" "$HOME/soundbooth-project"

# 3. (Optional) Remove unused ollama / open-webui test install
if snap list 2>/dev/null | pipe_has -q open-webui || command -v ollama >/dev/null 2>&1; then
    echo "Detected possible ollama / open-webui test components."
    read -r -p "Remove them? (y/N) " ans
    if [[ "$ans" =~ ^[Yy] ]]; then
        sudo snap remove open-webui 2>/dev/null || true
        # ollama is often a manual install or docker; document manual removal
        echo "If ollama was installed via script, remove manually."
    fi
fi

# 4. User services: NOT enabled here. audio-routing/scripts/install-soundbooth-system.sh owns the
#    unit set (REBUILD.md runs it next). This step used to enable vlc.service (retired; VLC fights
#    ffmpeg-capture for the ATEM's USB video) and qpwgraph.service (manual-only per SYSTEM-STATE).
echo "User services are installed and enabled by audio-routing/scripts/install-soundbooth-system.sh (next REBUILD step)."

echo "=== Basic provision step complete ==="
echo "Next: restore configs from backup, run REBUILD steps, power on Presonus, test audio."
echo "See ../REBUILD.md"
