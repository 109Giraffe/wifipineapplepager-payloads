# SpectrumWatch

**Author:** Sky_Hex  
**Version:** 2.1  
**Platform:** Hak5 WiFi Pineapple Pager

SpectrumWatch is a passive receive-activity monitor for the Pager's Wi-Fi monitor interfaces and the local Bluetooth controller. It records counter changes and can send Pager notifications when activity drops sharply compared with a short startup baseline.

## Files

- `payload.sh` — one-button start/stop toggle.
- `monitor.sh` — background counter monitor.
- `_hak5_manifest.json` — Pager payload metadata.

## Use

1. Install the SpectrumWatch payload through the Pager payload library.
2. Run **SpectrumWatch** once to start monitoring.
3. Run it again to stop the recorded monitor process.
4. Review logs under `/mmc/root/loot/spectrumwatch/`.

Log files:
- `monitor.log` — monitor output and diagnostic messages.
- `incidents.log` — timestamped events and alerts.
- `spectrumwatch.pid` — PID of the active monitor process.

The launcher resolves `monitor.sh` relative to its own installed directory, rather than relying on a hard-coded payload path. It exports the Pager's Bash `ALERT` function to the monitor process when that function is available.

## What it monitors

- RX packet counters on `wlan0mon` and `wlan1mon`.
- RX dropped-packet and RX error counters on those interfaces.
- Bluetooth controller counters reported by `hciconfig hci0`, when available.

The monitor takes four samples at five-second intervals to establish a baseline. It reports a significant activity decrease only when the baseline is high enough to make that comparison meaningful.

## Important limitations

SpectrumWatch is a **heuristic receive-activity anomaly monitor**, not a dedicated RF spectrum analyser and not proof of interference, jamming, or malicious activity.

- Low traffic, channel changes, interface resets, driver behaviour, power management, or a quiet environment can cause activity to fall.
- Linux interface counters describe what the driver reports; they do not measure all RF energy in the environment.
- Bluetooth values are controller-reported HCI counters, not a complete measurement of over-the-air Bluetooth activity.
- A low or unavailable baseline can make a drop inconclusive.
- Availability of interfaces, `hciconfig`, and Pager notification support depends on the device and firmware configuration.

Use the alerts as prompts to investigate the device and environment, not as definitive diagnoses.

## Requirements

- Hak5 WiFi Pineapple Pager with the payload installed.
- Bash for the launcher and background monitor process.
- Wi-Fi monitor interfaces for Wi-Fi counter monitoring.
- `hciconfig` and an available `hci0` controller for Bluetooth counter monitoring.

If the monitor does not start, inspect `monitor.log` and confirm that the expected interfaces and utilities are available.
