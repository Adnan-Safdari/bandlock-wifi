<div align="center">

# BandLock WiFi

Reliable 2.4 GHz WiFi preference tool for Linux systems using NetworkManager

[![Bash](https://img.shields.io/badge/Bash-Script-121011?style=flat-square&logo=gnubash)](https://www.gnu.org/software/bash/)
[![Linux](https://img.shields.io/badge/Platform-Linux-FCC624?style=flat-square&logo=linux&logoColor=black)](https://kernel.org/)
[![NetworkManager](https://img.shields.io/badge/NetworkManager-nmcli-1f6feb?style=flat-square)](https://networkmanager.dev/)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](LICENSE)

A practical command-line utility that scans nearby WiFi access points, connects by BSSID, and applies a persistent 2.4 GHz preference to improve stability on hardware that struggles with 5 GHz connections.

[Quick Start](#-quick-start) • [Features](#-key-features) • [Troubleshooting](#-troubleshooting) • [Screenshots](#-screenshots)

</div>

---

## Overview

BandLock WiFi is designed for Linux users who need connection stability over peak wireless throughput. It provides direct access-point selection and profile-level band preference tuning through NetworkManager.

### Why this was built

Some chipsets, including Realtek RTL8822CE in certain Linux environments, can show unstable 5 GHz behavior. Typical symptoms include:

- Frequent disconnects or reconnect loops
- Authentication failures on 5 GHz
- Stable operation on 2.4 GHz in the same location

BandLock WiFi helps enforce the more reliable path.

---

## Key Features

- Interactive terminal interface for scanning and connecting
- Full network visibility: SSID, BSSID, signal, frequency band, channel, security
- BSSID-based connection flow to target specific access points
- Saved-profile first strategy with password prompt only when required
- Persistent profile update to prefer 2.4 GHz with wifi.band bg
- Fallback connection behavior for common AP selection issues

---

## Requirements

- Linux system
- NetworkManager installed and managing your wireless adapter
- nmcli available in your shell path

Install dependencies on Ubuntu or Debian:

```bash
sudo apt update
sudo apt install -y network-manager
```

---

## Quick Start

```bash
chmod +x smart_wifi.sh
./smart_wifi.sh
```

After launch:

1. Choose a network by number.
2. Enter the password if prompted.
3. The script connects and updates the active profile for 2.4 GHz preference.

---

## Screenshots

![BandLock WiFi Screenshot](screenshots/Screenshot.png)

---

## How It Works

1. Detects the active WiFi interface.
2. Performs a scan and parses network entries from nmcli.
3. Displays access points with signal and band metadata.
4. Connects by selected BSSID, with SSID fallback when needed.
5. Updates the active profile settings:
   - wifi.band bg
   - 802-11-wireless.cloned-mac-address permanent

---

## Tested Environment

- Ubuntu 22.04 and 24.04
- NetworkManager with nmcli
- Realtek RTL8822CE and RTL8822BU

---

## Troubleshooting

### nmcli not found

Install NetworkManager tools and retry.

### No WiFi interface detected

Confirm your adapter is enabled and recognized by the kernel.

### Connection still returns to 5 GHz

Verify the active profile has the band preference set:

```bash
nmcli connection show "<active-connection-name>" | grep 802-11-wireless.band
```

### Repeated connection failure

Use rescan in the app (r), then select a different BSSID for the same SSID.

---

## Limitations

- Behavior depends on driver and chipset support.
- Results can vary across Linux distributions and NetworkManager versions.
- Managed enterprise networks may enforce policies that override local settings.

---

## License

Licensed under the MIT License. See [LICENSE](LICENSE).

---

<div align="center">

Made by Adnan Safdari

</div>
