# BandLock WiFi

BandLock WiFi is a lightweight Bash tool that helps Linux users prefer stable 2.4 GHz connections when 5 GHz is unreliable.

The script uses NetworkManager (`nmcli`) to scan nearby networks, connect to a selected access point by BSSID, and update the active connection profile to use the 2.4 GHz band (`wifi.band bg`).

## Problem Statement

This project was developed to address a common Linux networking issue where certain chipsets, such as the  **Realtek RTL8822CE** , exhibit unreliable 5 GHz connectivity.

Common symptoms include:

- Frequent disconnects on 5 GHz
- Authentication loops or failed reconnects
- Stable behavior on 2.4 GHz under the same conditions

## Why this exists

Some adapters and environments struggle with 5 GHz reliability (for example: intermittent drops, authentication loops, or poor signal behind walls). In many of those same environments, 2.4 GHz is slower but much more stable.

BandLock WiFi gives you direct control over the band you connect to.

## Features

- Interactive terminal UI for scanning and selecting networks
- Shows SSID, BSSID, signal, channel, band, and security details
- Connects to a specific AP using BSSID when available
- Uses saved credentials first and prompts only when needed
- Applies persistent 2.4 GHz preference on the active profile (`wifi.band bg`)
- Includes reconnect and fallback logic for common connection issues

## Requirements

- Linux with NetworkManager
- `nmcli` available in `PATH`
- A WiFi interface managed by NetworkManager

Install NetworkManager tools on Ubuntu/Debian:

```bash
sudo apt update
sudo apt install -y network-manager
```

## Quick Start

```bash
chmod +x smart_wifi.sh
./smart_wifi.sh
```

Then:

1. Select a network number from the list.
2. Enter a password if prompted.
3. The script will attempt connection and apply 2.4 GHz preference to the active profile.

## How it works

1. Detects the WiFi interface.
2. Scans and parses nearby networks with `nmcli`.
3. Lets you choose a specific AP from the list.
4. Connects using BSSID (or falls back to SSID when needed).
5. Updates the active NetworkManager profile:
   - `wifi.band bg` (prefer 2.4 GHz)
   - `802-11-wireless.cloned-mac-address permanent`

## Tested Environment

- Ubuntu 22.04 and 24.04
- NetworkManager (`nmcli`)
- Realtek RTL8822CE and RTL8822BU

## Troubleshooting

- `nmcli not found`
  - Install NetworkManager tools and retry.
- No WiFi interface detected
  - Ensure wireless hardware is enabled and recognized by the kernel.
- Script connects but still returns to 5 GHz
  - Verify the active profile was updated:

```bash
nmcli connection show "<active-connection-name>" | grep 802-11-wireless.band
```

- Connection fails repeatedly
  - Rescan in the script (`r`), then choose a different AP/BSSID for the same SSID.

## Limitations

- Depends on NetworkManager behavior and driver support.
- Results may vary across chipsets and distro versions.
- Enterprise-managed WiFi setups may override local profile settings.

## Screenshots

![BandLock WiFi Screenshot](screenshots/Screenshot.png)

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
