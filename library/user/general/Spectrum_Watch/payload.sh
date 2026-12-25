#!/bin/bash
# Title: SpectrumWatch
# Description: Passive Wi-Fi and Bluetooth receive-activity anomaly monitor
# Author: Sky_Hex
# Version: 2.1

LOG_DIR="/mmc/root/loot/spectrumwatch"
PID_FILE="$LOG_DIR/spectrumwatch.pid"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
MONITOR="$SCRIPT_DIR/monitor.sh"

mkdir -p "$LOG_DIR"

alert_user() {
    if declare -F ALERT >/dev/null 2>&1; then
        ALERT "$1"
    else
        echo "$1"
    fi
}

if [ ! -f "$MONITOR" ]; then
    alert_user "SpectrumWatch: monitor.sh is missing"
    exit 1
fi

# Toggle behaviour: an active instance is stopped; otherwise start monitoring.
if [ -f "$PID_FILE" ]; then
    PID="$(cat "$PID_FILE" 2>/dev/null)"
    case "$PID" in
        ''|*[!0-9]*) PID="" ;;
    esac

    if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
        kill "$PID" 2>/dev/null
        sleep 2
        if kill -0 "$PID" 2>/dev/null; then
            alert_user "SpectrumWatch: stop signal sent, but process is still running"
            exit 1
        fi
        rm -f "$PID_FILE"
        alert_user "SpectrumWatch stopped"
        exit 0
    fi

    rm -f "$PID_FILE"
fi

# The monitor runs under Bash so the Pager ALERT function can be exported
# into the background process and used for on-screen notifications.
if declare -F ALERT >/dev/null 2>&1; then
    export -f ALERT
fi

bash "$MONITOR" </dev/null >> "$LOG_DIR/monitor.log" 2>&1 &
PID=$!
echo "$PID" > "$PID_FILE"

sleep 1
if kill -0 "$PID" 2>/dev/null; then
    alert_user "SpectrumWatch started (PID $PID)"
else
    rm -f "$PID_FILE"
    alert_user "SpectrumWatch failed to start; check monitor.log"
    exit 1
fi

exit 0
