#!/bin/bash
# install-whisper-cpp.sh — build whisper.cpp (speech-to-text) for the sermon podcast prep job.
# No root: cmake comes from pip in a private build venv (the apt cmake needs sudo), the binary is
# statically linked, everything lives under ~/.local/share/soundbooth/whisper:
#   bin/whisper-cli      models/ggml-<model>.bin      src/ (git checkout)      build-venv/
#
#   install-whisper-cpp.sh            build + fetch the model (idempotent; rebuilds if the version changed)
#   install-whisper-cpp.sh --check    report what is installed, change nothing
#
# Env: WHISPER_VERSION (pinned tag), WHISPER_MODEL (default small.en), WHISPER_PREFIX, WHISPER_JOBS.
# CPU-heavy for a few minutes: never run it during a service.
set -euo pipefail
VERSION="${WHISPER_VERSION:-v1.9.6}"
MODEL="${WHISPER_MODEL:-small.en}"
PREFIX="${WHISPER_PREFIX:-$HOME/.local/share/soundbooth/whisper}"
JOBS="${WHISPER_JOBS:-6}"
BIN="$PREFIX/bin/whisper-cli"

if [[ "${1:-}" == --check ]]; then
    echo "whisper-cli: $([[ -x "$BIN" ]] && echo "$BIN ($(cat "$PREFIX/VERSION" 2>/dev/null || echo '?'))" || echo MISSING)"
    echo "model:       $(ls "$PREFIX"/models/ggml-*.bin 2>/dev/null | tr '\n' ' ' || true)"
    [[ -x "$BIN" && -f "$PREFIX/models/ggml-$MODEL.bin" ]]; exit
fi
if systemctl --user is-active --quiet ffmpeg-srt-relay.service; then
    echo "the livestream is live: build after the service" >&2; exit 3
fi

mkdir -p "$PREFIX/bin" "$PREFIX/models"
if [[ ! -x "$BIN" || "$(cat "$PREFIX/VERSION" 2>/dev/null)" != "$VERSION" ]]; then
    [[ -x "$PREFIX/build-venv/bin/cmake" ]] || {
        python3 -m venv "$PREFIX/build-venv"
        "$PREFIX/build-venv/bin/pip" install --quiet 'cmake>=3.28,<5'
    }
    rm -rf "$PREFIX/src"
    git clone --quiet --depth 1 --branch "$VERSION" https://github.com/ggml-org/whisper.cpp "$PREFIX/src"
    cd "$PREFIX/src"
    nice -n 10 "$PREFIX/build-venv/bin/cmake" -S . -B build -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=OFF -DWHISPER_BUILD_TESTS=OFF -DWHISPER_BUILD_SERVER=OFF >/dev/null
    nice -n 10 "$PREFIX/build-venv/bin/cmake" --build build -j "$JOBS" --target whisper-cli >/dev/null
    install -m 0755 build/bin/whisper-cli "$BIN"
    echo "$VERSION" >"$PREFIX/VERSION"
    echo "built whisper-cli $VERSION"
fi
if [[ ! -f "$PREFIX/models/ggml-$MODEL.bin" ]]; then
    # upstream's own download script (Hugging Face), into our models dir
    bash "$PREFIX/src/models/download-ggml-model.sh" "$MODEL" "$PREFIX/models" >/dev/null 2>&1
    echo "downloaded model $MODEL"
fi
"$BIN" --help >/dev/null 2>&1 && echo "ok: $BIN, model $PREFIX/models/ggml-$MODEL.bin"
