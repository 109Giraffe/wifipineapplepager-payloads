
#!/bin/sh
# Title: SpectrumWatch
# Description: Passive WiFi and Bluetooth receive-activity monitor
# Author: Sky_Hex
# Version: 2.0

INTERVAL=5
BASELINE_SAMPLES=4

LOG_DIR="/mmc/root/loot/spectrumwatch"
LOG_FILE="$LOG_DIR/incidents.log"

mkdir -p "$LOG_DIR"

log_event() {
    MSG="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$MSG"
    echo "$MSG" >> "$LOG_FILE"
}

notify() {
    log_event "SPECTRUMWATCH: $1"
   
    if command -v ALERT >/dev/null 2>&1; then
        ALERT "SpectrumWatch: $1"
    else
        log_event "WARNING: Pager ALERT command unavailable"
    fi

}

read_stat() {
    VALUE=$(cat "/sys/class/net/$1/statistics/$2" 2>/dev/null)

    case "$VALUE" in
        ''|*[!0-9]*) echo 0 ;;
        *) echo "$VALUE" ;;
    esac
}

# --------------------------------------------------
# INITIAL WIFI COUNTERS
# --------------------------------------------------

PREV0=$(read_stat wlan0mon rx_packets)
PREV1=$(read_stat wlan1mon rx_packets)

PREV_BAD0=$(($(read_stat wlan0mon rx_dropped) + $(read_stat wlan0mon rx_errors)))
PREV_BAD1=$(($(read_stat wlan1mon rx_dropped) + $(read_stat wlan1mon rx_errors)))

SUM0=0
SUM1=0
SAMPLES0=0
SAMPLES1=0

BASE0=0
BASE1=0

LOW0=0
LOW1=0

ALERTED0=0
ALERTED1=0

# --------------------------------------------------
# BLUETOOTH COUNTER HELPERS
# --------------------------------------------------

BT_INFO=""
BT_WAS_UP=0

bt_read_info() {
    BT_INFO=$(hciconfig hci0 2>/dev/null)
}

bt_value() {
    echo "$BT_INFO" | sed -n "s/.*$1:\\([0-9][0-9]*\\).*/\\1/p" | head -n 1
}

BT_RX_BYTES=0
BT_EVENTS=0
BT_RX_ERRORS=0
BT_TX_ERRORS=0

bt_read_counters() {
    bt_read_info

    BT_RX_BYTES=$(bt_value "RX bytes")
    BT_EVENTS=$(bt_value "events")
    BT_RX_ERRORS=$(bt_value "RX errors")
    BT_TX_ERRORS=$(bt_value "TX errors")

    [ -n "$BT_RX_BYTES" ] || BT_RX_BYTES=0
    [ -n "$BT_EVENTS" ] || BT_EVENTS=0
    [ -n "$BT_RX_ERRORS" ] || BT_RX_ERRORS=0
    [ -n "$BT_TX_ERRORS" ] || BT_TX_ERRORS=0
}

PREV_BT_BYTES=0
PREV_BT_EVENTS=0
PREV_BT_ERRORS=0

SUM_BT_BYTES=0
SUM_BT_EVENTS=0
SAMPLES_BT=0

BASE_BT_BYTES=0
BASE_BT_EVENTS=0

BT_LOW=0
BT_ALERTED=0
BT_ERROR_ALERTED=0

# --------------------------------------------------
# STARTUP
# --------------------------------------------------

bt_read_counters

PREV_BT_BYTES=$BT_RX_BYTES
PREV_BT_EVENTS=$BT_EVENTS
PREV_BT_ERRORS=$((BT_RX_ERRORS + BT_TX_ERRORS))

if echo "$BT_INFO" | grep -q "UP RUNNING"; then
    BT_WAS_UP=1
fi

log_event "SpectrumWatch v2.0 started"
log_event "Monitoring wlan0mon, wlan1mon and Bluetooth hci0"
log_event "Calibration period: $((INTERVAL * BASELINE_SAMPLES)) seconds"

if [ "$BT_WAS_UP" -eq 1 ]; then
    log_event "Bluetooth controller is UP"
else
    log_event "WARNING: Bluetooth controller is not UP"
fi

# --------------------------------------------------
# MAIN MONITORING LOOP
# --------------------------------------------------

while true; do
    sleep "$INTERVAL"

    # ==============================================
    # WIFI INTERFACE 0
    # ==============================================

    CUR0=$(read_stat wlan0mon rx_packets)
    DROP0=$(read_stat wlan0mon rx_dropped)
    ERR0=$(read_stat wlan0mon rx_errors)

    RATE0=$((CUR0 - PREV0))
    [ "$RATE0" -lt 0 ] && RATE0=0
    PREV0=$CUR0

    BAD0=$((DROP0 + ERR0))
    BAD_DELTA0=$((BAD0 - PREV_BAD0))
    [ "$BAD_DELTA0" -lt 0 ] && BAD_DELTA0=0
    PREV_BAD0=$BAD0

    if [ "$BAD_DELTA0" -gt 0 ]; then
        notify "wlan0mon reported $BAD_DELTA0 new receive errors or drops"
    fi

    if [ "$SAMPLES0" -lt "$BASELINE_SAMPLES" ]; then
        SUM0=$((SUM0 + RATE0))
        SAMPLES0=$((SAMPLES0 + 1))

        if [ "$SAMPLES0" -eq "$BASELINE_SAMPLES" ]; then
            BASE0=$((SUM0 / BASELINE_SAMPLES))
            log_event "wlan0mon baseline: $BASE0 packets per interval"
        fi
    elif [ "$BASE0" -ge 10 ]; then
        if [ $((RATE0 * 10)) -le "$BASE0" ]; then
            LOW0=$((LOW0 + 1))
        else
            LOW0=0
        fi

        if [ "$LOW0" -ge 3 ] && [ "$ALERTED0" -eq 0 ]; then
            notify "wlan0mon receive activity dropped significantly"
            ALERTED0=1
        fi

        if [ "$ALERTED0" -eq 1 ] && [ $((RATE0 * 2)) -ge "$BASE0" ]; then
            log_event "wlan0mon receive activity recovered"
            ALERTED0=0
            LOW0=0
        fi
    fi

    # ==============================================
    # WIFI INTERFACE 1
    # ==============================================

    CUR1=$(read_stat wlan1mon rx_packets)
    DROP1=$(read_stat wlan1mon rx_dropped)
    ERR1=$(read_stat wlan1mon rx_errors)

    RATE1=$((CUR1 - PREV1))
    [ "$RATE1" -lt 0 ] && RATE1=0
    PREV1=$CUR1

    BAD1=$((DROP1 + ERR1))
    BAD_DELTA1=$((BAD1 - PREV_BAD1))
    [ "$BAD_DELTA1" -lt 0 ] && BAD_DELTA1=0
    PREV_BAD1=$BAD1

    if [ "$BAD_DELTA1" -gt 0 ]; then
        notify "wlan1mon reported $BAD_DELTA1 new receive errors or drops"
    fi

    if [ "$SAMPLES1" -lt "$BASELINE_SAMPLES" ]; then
        SUM1=$((SUM1 + RATE1))
        SAMPLES1=$((SAMPLES1 + 1))

        if [ "$SAMPLES1" -eq "$BASELINE_SAMPLES" ]; then
            BASE1=$((SUM1 / BASELINE_SAMPLES))
            log_event "wlan1mon baseline: $BASE1 packets per interval"
        fi
    elif [ "$BASE1" -ge 10 ]; then
        if [ $((RATE1 * 10)) -le "$BASE1" ]; then
            LOW1=$((LOW1 + 1))
        else
            LOW1=0
        fi

        if [ "$LOW1" -ge 3 ] && [ "$ALERTED1" -eq 0 ]; then
            notify "wlan1mon receive activity dropped significantly"
            ALERTED1=1
        fi

        if [ "$ALERTED1" -eq 1 ] && [ $((RATE1 * 2)) -ge "$BASE1" ]; then
            log_event "wlan1mon receive activity recovered"
            ALERTED1=0
            LOW1=0
        fi
    fi

    # ==============================================
    # BLUETOOTH CONTROLLER MONITORING
    # ==============================================

    bt_read_counters

    if echo "$BT_INFO" | grep -q "UP RUNNING"; then

        # Controller has just come back online
        if [ "$BT_WAS_UP" -eq 0 ]; then
            log_event "Bluetooth controller recovered"

            PREV_BT_BYTES=$BT_RX_BYTES
            PREV_BT_EVENTS=$BT_EVENTS
            PREV_BT_ERRORS=$((BT_RX_ERRORS + BT_TX_ERRORS))

            SUM_BT_BYTES=0
            SUM_BT_EVENTS=0
            SAMPLES_BT=0

            BASE_BT_BYTES=0
            BASE_BT_EVENTS=0

            BT_LOW=0
            BT_ALERTED=0
            BT_ERROR_ALERTED=0

            BT_WAS_UP=1
        else

            # Calculate received activity since last interval
            BT_BYTE_RATE=$((BT_RX_BYTES - PREV_BT_BYTES))
            BT_EVENT_RATE=$((BT_EVENTS - PREV_BT_EVENTS))

            [ "$BT_BYTE_RATE" -lt 0 ] && BT_BYTE_RATE=0
            [ "$BT_EVENT_RATE" -lt 0 ] && BT_EVENT_RATE=0

            PREV_BT_BYTES=$BT_RX_BYTES
            PREV_BT_EVENTS=$BT_EVENTS

            # Check controller error counters
            BT_ERRORS=$((BT_RX_ERRORS + BT_TX_ERRORS))
            BT_ERROR_DELTA=$((BT_ERRORS - PREV_BT_ERRORS))

            [ "$BT_ERROR_DELTA" -lt 0 ] && BT_ERROR_DELTA=0
            PREV_BT_ERRORS=$BT_ERRORS

            if [ "$BT_ERROR_DELTA" -gt 0 ]; then
                notify "Bluetooth controller reported $BT_ERROR_DELTA new errors"
                BT_ERROR_ALERTED=1
            fi

            # Establish Bluetooth receive baseline
            if [ "$SAMPLES_BT" -lt "$BASELINE_SAMPLES" ]; then
                SUM_BT_BYTES=$((SUM_BT_BYTES + BT_BYTE_RATE))
                SUM_BT_EVENTS=$((SUM_BT_EVENTS + BT_EVENT_RATE))
                SAMPLES_BT=$((SAMPLES_BT + 1))

                if [ "$SAMPLES_BT" -eq "$BASELINE_SAMPLES" ]; then
                    BASE_BT_BYTES=$((SUM_BT_BYTES / BASELINE_SAMPLES))
                    BASE_BT_EVENTS=$((SUM_BT_EVENTS / BASELINE_SAMPLES))

                    log_event "Bluetooth baseline: $BASE_BT_BYTES RX bytes and $BASE_BT_EVENTS HCI events per interval"

                    if [ "$BASE_BT_BYTES" -lt 64 ] || [ "$BASE_BT_EVENTS" -lt 10 ]; then
                        log_event "Bluetooth baseline activity is low; receive-drop detection may be inconclusive"
                    fi
                fi

            else

                # Only assess drops when there was enough baseline activity
                if [ "$BASE_BT_BYTES" -ge 64 ] && [ "$BASE_BT_EVENTS" -ge 10 ]; then

                    if [ $((BT_BYTE_RATE * 10)) -le "$BASE_BT_BYTES" ] && \
                       [ $((BT_EVENT_RATE * 10)) -le "$BASE_BT_EVENTS" ]; then

                        BT_LOW=$((BT_LOW + 1))
                    else
                        BT_LOW=0
                    fi

                    if [ "$BT_LOW" -ge 3 ] && [ "$BT_ALERTED" -eq 0 ]; then
                        notify "Bluetooth controller-reported receive activity dropped significantly"
                        BT_ALERTED=1
                    fi

                    if [ "$BT_ALERTED" -eq 1 ] && \
                       { [ $((BT_BYTE_RATE * 2)) -ge "$BASE_BT_BYTES" ] || \
                         [ $((BT_EVENT_RATE * 2)) -ge "$BASE_BT_EVENTS" ]; }; then

                        log_event "Bluetooth receive activity recovered"
                        BT_ALERTED=0
                        BT_LOW=0
                    fi
                fi
            fi
        fi

    else
        if [ "$BT_WAS_UP" -eq 1 ]; then
            notify "Bluetooth controller is no longer UP/RUNNING"
            BT_WAS_UP=0
            BT_LOW=0
            BT_ALERTED=0
        fi
    fi

done

