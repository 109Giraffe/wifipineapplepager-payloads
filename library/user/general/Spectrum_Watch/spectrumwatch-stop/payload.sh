#!/bin/sh

P="/mmc/root/loot/spectrumwatch/spectrumwatch.pid"

if [ ! -f "$P" ]; then
    echo "SpectrumWatch is not running"
    exit 0
fi

PID=$(cat "$P")

case "$PID" in
    ''|*[!0-9]*)
        rm -f "$P"
        echo "Invalid PID file removed"
        exit 0
        ;;
esac

if ! kill -0 "$PID" 2>/dev/null; then
    rm -f "$P"
    echo "SpectrumWatch already stopped"
    exit 0
fi

kill "$PID"

sleep 2

if kill -0 "$PID" 2>/dev/null; then
    echo "WARNING: Monitor process still exists"
else
    rm -f "$P"
    echo "SpectrumWatch stopped successfully"
fi

exit 0
