
#!/bin/bash

# Title: SpectrumWatch Start
# Description: Start passive SpectrumWatch monitoring
# Author: Sky_Hex
# Version: 2.1

D="/mmc/root/loot/spectrumwatch"
P="$D/spectrumwatch.pid"
S="/mmc/root/payloads/user/general/spectrumwatch/monitor.sh"

mkdir -p "$D"

if [ ! -f "$S" ]; then
    ALERT "SpectrumWatch monitor script not found"
    exit 1
fi

if [ -f "$P" ]; then
    PID=$(cat "$P")

    case "$PID" in
        ''|*[!0-9]*) PID="" ;;
    esac

    if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
        ALERT "SpectrumWatch is already running"
        exit 0
    fi

    rm -f "$P"
fi

rm -f "$D/stop"

# Pass the Pager ALERT function into the child Bash process.
if declare -F ALERT >/dev/null 2>&1; then
    export -f ALERT
fi

bash "$S" </dev/null >> "$D/monitor.log" 2>&1 &

PID=$!
echo "$PID" > "$P"

sleep 1

if kill -0 "$PID" 2>/dev/null; then
    ALERT "SpectrumWatch started - PID $PID"
else
    rm -f "$P"
    ALERT "SpectrumWatch failed to start"
fi

exit 0

