#!/usr/bin/env bash
# Send a phone alert through Pushover and/or ntfy (whichever are configured in notify.conf).
# Pushover is the dependable one on the operator's iPhone (ntfy.sh pushes did not show as banners there,
# 2026-11-17); ntfy stays as a second channel and a browsable history.
#
#   booth-notify.sh [--key KEY] [--gap SEC] [--priority auto|1..5] [--tags a,b] "Title" "Message"
#   booth-notify.sh --flush        resend spooled alerts (booth-alert-watch runs this every minute)
#
#   --key       dedupe key: the same key is sent at most once per --gap seconds (default: the title)
#   --gap       seconds between repeats of the same key (default 600)
#   --no-spool  if sending fails, drop the alert instead of queueing it for --flush
#   --priority  ntfy priority 1 (min) .. 5 (max). "auto" (default): 4 while the stream is live or on
#               Sunday 08:30-11:59 (service window), else 2 (shows quietly, no sound on most phones).
#
# Config: ~/.config/soundbooth/notify.conf (NOT in git; the topic name is the password)
#   NTFY_SERVER=https://ntfy.sh
#   NTFY_TOPIC=booth-<random>
#   PUSHOVER_TOKEN=<application API token>   PUSHOVER_USER=<user key>
#   TELEGRAM_BOT_TOKEN=<from @BotFather>      TELEGRAM_CHAT_ID=<the volunteers' group, negative number>
#     (Telegram: free app for volunteers; quiet-week alerts are sent silently, urgent ones say so up front.)
# Priority map ntfy -> Pushover: 1,2 -> -1 (quiet) · 3 -> 0 · 4,5 -> 1 (high: bypasses quiet hours).
# Messages carry booth events only (no names, no stream keys). Never fails the caller: always exit 0.
# If sending fails (internet down — often the very thing being reported), the alert is spooled to
# ~/.local/state/soundbooth/notify-spool and resent by --flush, marked "(delayed, HH:MM)".
# BOOTH_NOTIFY_DRY_RUN=1 prints what would be sent instead of sending (tests).

set -uo pipefail
CONF="${BOOTH_NOTIFY_CONF:-${HOME}/.config/soundbooth/notify.conf}"
STATE="${BOOTH_NOTIFY_STATE:-${XDG_RUNTIME_DIR:-/tmp}/booth-notify}"
SPOOL="${BOOTH_NOTIFY_SPOOL:-${HOME}/.local/state/soundbooth/notify-spool}"
KEY="" GAP=600 PRIO=auto TAGS="" NOSPOOL=0
while [[ $# -gt 2 ]]; do
    case "$1" in
        --key) KEY="$2"; shift 2 ;;
        --gap) GAP="$2"; shift 2 ;;
        --priority) PRIO="$2"; shift 2 ;;
        --tags) TAGS="$2"; shift 2 ;;
        --no-spool) NOSPOOL=1; shift ;;
        *) break ;;
    esac
done
FLUSH=0; [[ "${1:-}" == --flush ]] && FLUSH=1
TITLE="${1:-Booth}"; MSG="${2:-}"
KEY="${KEY:-$TITLE}"

# shellcheck disable=SC1090
[[ -f "$CONF" ]] && source "$CONF"
NTFY_SERVER="${NTFY_SERVER:-https://ntfy.sh}"
if [[ -z "${NTFY_TOPIC:-}" && -z "${PUSHOVER_TOKEN:-}" && -z "${TELEGRAM_BOT_TOKEN:-}" ]]; then echo "booth-notify: no NTFY_TOPIC / PUSHOVER_TOKEN / TELEGRAM_BOT_TOKEN in $CONF — not sent: $TITLE" >&2; exit 0; fi

send() {  # prio tags title msg -> 0 if at least one configured service accepted it
    if [[ "${BOOTH_NOTIFY_DRY_RUN:-0}" == 1 ]]; then
        echo "DRY-RUN priority=$1 tags=$2 title=$3 message=$4"; return "${BOOTH_NOTIFY_DRY_FAIL:-0}"
    fi
    local ok=1 code po
    if [[ -n "${PUSHOVER_TOKEN:-}" && -n "${PUSHOVER_USER:-}" ]]; then
        case "$1" in 1|2) po=-1 ;; 3) po=0 ;; *) po=1 ;; esac
        code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' \
            --form-string "token=$PUSHOVER_TOKEN" --form-string "user=$PUSHOVER_USER" \
            --form-string "title=$3" --form-string "message=${4:-$3}" --form-string "priority=$po" \
            https://api.pushover.net/1/messages.json 2>/dev/null)
        [[ "$code" == 200 ]] && ok=0
    fi
    if [[ -n "${TELEGRAM_BOT_TOKEN:-}" && -n "${TELEGRAM_CHAT_ID:-}" ]]; then
        local silent=false head=""
        case "$1" in 1|2) silent=true ;; 5) head="URGENT: " ;; esac
        # The token goes in via a curl config on stdin, not the command line (ps shows arguments).
        code=$(printf 'url = "https://api.telegram.org/bot%s/sendMessage"\n' "$TELEGRAM_BOT_TOKEN" | \
            curl -s -m 10 -o /dev/null -w '%{http_code}' -K - \
            --form-string "chat_id=$TELEGRAM_CHAT_ID" --form-string "text=${head}$3"$'\n'"${4}" \
            --form-string "disable_notification=$silent" 2>/dev/null)
        [[ "$code" == 200 ]] && ok=0
    fi
    if [[ -n "${NTFY_TOPIC:-}" ]]; then
        code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' -H "Title: $3" -H "Priority: $1" ${2:+-H "Tags: $2"} \
            --data-binary "$4" "$NTFY_SERVER/$NTFY_TOPIC" 2>/dev/null)
        [[ "$code" == 200 ]] && ok=0
    fi
    return $ok
}

if (( FLUSH )); then
    [[ -s "$SPOOL" ]] || exit 0
    mv "$SPOOL" "$SPOOL.sending" 2>/dev/null || exit 0
    while IFS=$'\x1f' read -r ts p tg ti me; do   # 0x1F: unlike tabs, empty fields survive read
        if ! send "$p" "$tg" "$ti" "$me (delayed, $(date -d "@$ts" +%H:%M))"; then
            printf '%s\x1f%s\x1f%s\x1f%s\x1f%s\n' "$ts" "$p" "$tg" "$ti" "$me" >> "$SPOOL"
        fi
    done < "$SPOOL.sending"
    rm -f "$SPOOL.sending"
    exit 0
fi

if [[ "$PRIO" == auto ]]; then
    PRIO=2
    systemctl --user is-active --quiet ffmpeg-srt-relay.service 2>/dev/null && PRIO=4
    hm=$(date +%H%M); [[ "$(date +%u)" == 7 && 10#$hm -ge 830 && 10#$hm -le 1159 ]] && PRIO=4
fi

# rate limit per key
mkdir -p "$STATE" 2>/dev/null
kf="$STATE/$(printf '%s' "$KEY" | md5sum | cut -c1-16)"
now=$(date +%s)
if [[ -f "$kf" ]] && (( now - $(cat "$kf" 2>/dev/null || echo 0) < GAP )); then
    echo "booth-notify: suppressed (same alert within ${GAP}s): $TITLE" >&2; exit 0
fi
echo "$now" > "$kf"

if send "$PRIO" "$TAGS" "$TITLE" "$MSG"; then
    echo "booth-notify: sent (p$PRIO): $TITLE" >&2
elif (( NOSPOOL )); then
    echo "booth-notify: send failed (not queued): $TITLE" >&2
else
    mkdir -p "$(dirname "$SPOOL")"
    printf '%s\x1f%s\x1f%s\x1f%s\x1f%s\n' "$now" "$PRIO" "$TAGS" "$TITLE" "${MSG//$'\n'/ }" >> "$SPOOL"
    tail -n 200 "$SPOOL" > "$SPOOL.tmp" 2>/dev/null && mv "$SPOOL.tmp" "$SPOOL"   # bounded
    echo "booth-notify: send failed (spooled for retry): $TITLE" >&2
fi
exit 0
