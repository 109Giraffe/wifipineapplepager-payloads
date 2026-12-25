#!/bin/sh

D="/mmc/root/loot/spectrumwatch"
P="$D/spectrumwatch.pid"
S="/mmc/root/payloads/user/general/spectrumwatch/monitor.sh"

mkdir -p "$D"

if [ -f "$P" ]; then
    PID=$(cat "$P")

    case "$PID" in
        ''|*[!0-9]*) PID="" ;;
    esac

    if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
        kill "$PID"
        rm -f "$P"
        echo "SpectrumWatch stopped"
        exit 0
    fi

    rm -f "$P"
fi

rm -f "$D/stop"

sh "$S" </dev/null >> "$D/monitor.log" 2>&1 &

echo "$!" > "$P"

echo "SpectrumWatch started"
exit 0
