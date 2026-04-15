#!/usr/bin/env bash
# ---------------------------------------------
# BandLock WiFi (2.4GHz Preferred)- Scan, List, and Connect
# Ubuntu/Debian | requires: nmcli
# Made by: h3lltr0n1x (GitHub: @Adnan-Safdari)
# ---------------------------------------------

# ── Colours ───────────────────────────────────
R='\033[0;31m'
G='\033[0;32m'
Y='\033[0;33m'
C='\033[0;36m'
W='\033[1;37m'
DIM='\033[2m'
BOLD='\033[1m'
RST='\033[0m'

COL_5G='\033[38;5;39m'
COL_24='\033[38;5;208m'
COL_6G='\033[38;5;129m'
COL_UNK='\033[38;5;245m'

SIG_EX='\033[38;5;46m'
SIG_GD='\033[38;5;154m'
SIG_FA='\033[38;5;220m'
SIG_PO='\033[38;5;196m'

# ── State ─────────────────────────────────────
WIFI_IFACE=""
AUTHOR_CREDIT="Made by h3lltr0n1x (GitHub: @Adnan-Safdari)"
declare -a  N_SSID N_BSSID N_SIGNAL N_FREQ N_CHAN N_SECURITY N_ACTIVE
NET_COUNT=0

# ── Helpers ───────────────────────────────────
COLS=$(tput cols 2>/dev/null || echo 80)

hr() { printf "${DIM}"; printf '─%.0s' $(seq 1 "$COLS"); printf "${RST}\n"; }

banner() {
    clear
    echo
    echo -e "${COL_5G}${BOLD}  📡  BandLock WiFi (2.4GHz Preferred)${RST}"
    echo -e "  ${DIM}${AUTHOR_CREDIT}${RST}"
    hr

    local cur
    cur=$(nmcli -t -f active,ssid dev wifi 2>/dev/null \
          | awk -F: '/^yes/{print $2}' | head -1 || true)
    if [[ -n "$cur" ]]; then
        echo -e "  ${DIM}Connected to:${RST} ${G}${BOLD}${cur}${RST}   ${DIM}interface: ${WIFI_IFACE}${RST}"
    else
        echo -e "  ${R}Not connected${RST}   ${DIM}interface: ${WIFI_IFACE}${RST}"
    fi
    hr
    echo
}

signal_bar() {
    local pct="${1:-0}"
    (( pct > 100 )) && pct=100
    (( pct < 0   )) && pct=0
    local filled=$(( pct * 8 / 100 ))
    local empty=$(( 8 - filled ))
    local col
    if   (( pct >= 75 )); then col=$SIG_EX
    elif (( pct >= 50 )); then col=$SIG_GD
    elif (( pct >= 25 )); then col=$SIG_FA
    else                       col=$SIG_PO; fi
    printf "${col}"
    [[ $filled -gt 0 ]] && printf '█%.0s' $(seq 1 $filled)
    printf "${DIM}"
    [[ $empty  -gt 0 ]] && printf '░%.0s' $(seq 1 $empty)
    printf "${RST} ${col}%3d%%${RST}" "$pct"
}

band_label() {
    local mhz="${1//[^0-9]/}"
    [[ -z "$mhz" || "$mhz" -eq 0 ]] && { printf "${COL_UNK}  ?   ${RST}"; return; }
    if   (( mhz >= 5925 )); then printf "${COL_6G}6 GHz${RST}"
    elif (( mhz >= 5000 )); then printf "${COL_5G}5 GHz${RST}"
    elif (( mhz >= 2400 )); then printf "${COL_24}2.4G ${RST}"
    else                         printf "${COL_UNK}  ?   ${RST}"; fi
}

sec_label() {
    case "$1" in
        *WPA3*) printf "${G}WPA3${RST}" ;;
        *WPA2*) printf "${G}WPA2${RST}" ;;
        *WPA* ) printf "${Y}WPA1${RST}" ;;
        *WEP* ) printf "${R}WEP!${RST}" ;;
        *     ) printf "${DIM}OPEN${RST}" ;;
    esac
}

# ── Detect interface ──────────────────────────
detect_iface() {
    WIFI_IFACE=$(nmcli -t -f device,type dev 2>/dev/null \
                 | awk -F: '/wifi$/{print $1}' | head -1 || true)

    [[ -z "$WIFI_IFACE" ]] && \
    WIFI_IFACE=$(iw dev 2>/dev/null | awk '/Interface/{print $2}' | head -1 || true)

    [[ -z "$WIFI_IFACE" ]] && \
    WIFI_IFACE=$(ls /sys/class/net/*/wireless 2>/dev/null \
                 | head -1 | awk -F/ '{print $(NF-1)}' || true)

    if [[ -z "$WIFI_IFACE" ]]; then
        echo -e "${R}✗ No WiFi interface found.${RST}"
        exit 1
    fi
}

# ── Scan ─────────────────────────────────────
do_scan() {
    echo -e "\n  ${Y}⟳  Scanning…${RST}"

    nmcli -w 5 dev wifi rescan ifname "$WIFI_IFACE" >/dev/null 2>&1 || \
    nmcli -w 5 dev wifi rescan >/dev/null 2>&1 || true

    sleep 1

    NET_COUNT=0
    N_SSID=(); N_BSSID=(); N_SIGNAL=(); N_FREQ=()
    N_CHAN=();  N_SECURITY=(); N_ACTIVE=()

    local ssid="" bssid="" signal="" freq="" chan="" sec="" active=""

    _flush() {
        [[ -z "$bssid" ]] && return
        N_SSID[$NET_COUNT]="$ssid"
        N_BSSID[$NET_COUNT]="$bssid"
        N_SIGNAL[$NET_COUNT]="${signal:-0}"
        N_FREQ[$NET_COUNT]="${freq:-0}"
        N_CHAN[$NET_COUNT]="${chan:-?}"
        N_SECURITY[$NET_COUNT]="${sec}"
        N_ACTIVE[$NET_COUNT]="${active:-no}"
        (( NET_COUNT++ )) || true
        ssid=""; bssid=""; signal=""; freq=""; chan=""; sec=""; active=""
    }

    while IFS= read -r line; do
        [[ -z "$line" ]] && continue

        key="${line%%:*}"
        val="${line#*:}"
        val="${val#"${val%%[! ]*}"}"   # trim leading spaces
        val="${val%"${val##*[! ]}"}"   # trim trailing spaces
        key="${key#"${key%%[! ]*}"}"

        # Start a new record when a new SSID field appears after a BSSID.
        # nmcli multiline output is grouped, so we flush one complete network here.
        if [[ "$key" == "SSID" && -n "$bssid" ]]; then
            _flush
        fi

        case "$key" in
            SSID)     ssid="$val"   ;;
            BSSID)    bssid="$val"  ;;
            SIGNAL)   signal="$val" ;;
            FREQ)     freq="$val"   ;;
            CHAN)     chan="$val"   ;;
            SECURITY) sec="$val"    ;;
            ACTIVE)   active="$val" ;;
        esac

    done < <(nmcli -m multiline \
        -f SSID,BSSID,SIGNAL,FREQ,CHAN,SECURITY,ACTIVE \
        dev wifi list ifname "$WIFI_IFACE" 2>/dev/null || \
    nmcli -m multiline \
        -f SSID,BSSID,SIGNAL,FREQ,CHAN,SECURITY,ACTIVE \
        dev wifi list 2>/dev/null || true)

    _flush

    echo -e "  ${G}✓  Found ${NET_COUNT} network(s)${RST}"
}

# ── List ─────────────────────────────────────
do_list() {
    if [[ $NET_COUNT -eq 0 ]]; then
        echo -e "  ${Y}No networks found. Press r to rescan.${RST}\n"
        return
    fi

    printf "  ${BOLD}${W}%-3s  %-33s  %-5s  %-20s  %-3s  %-4s${RST}\n" \
           "#" "SSID" "Band" "Signal" "Ch" "Sec"
    hr

    local i
    for (( i=0; i<NET_COUNT; i++ )); do
        local ssid="${N_SSID[$i]}"
        [[ -z "$ssid" ]] && ssid="<hidden>"
        local sig="${N_SIGNAL[$i]:-0}"
        local freq="${N_FREQ[$i]:-0}"
        local chan="${N_CHAN[$i]:-?}"
        local sec="${N_SECURITY[$i]}"
        local active="${N_ACTIVE[$i]:-no}"

        local disp="$ssid"
        [[ ${#disp} -gt 31 ]] && disp="${disp:0:29}…"

        local arrow="  " ssid_col="$W" num_col="$COL_5G"
        [[ "$active" == "yes" ]] && { arrow="${G}▶ "; ssid_col="$G"; num_col="$G"; }

        printf "${arrow}${num_col}${BOLD}%-3s${RST}  ${ssid_col}%-33s${RST}  " \
               "$((i+1))" "$disp"
        band_label "$freq"
        printf "  "
        signal_bar "$sig"
        printf "  ${DIM}%-3s${RST}  " "$chan"
        sec_label "$sec"
        printf "\n"
    done

    hr
    printf "  ${DIM}${COL_5G}■${RST}${DIM} 5GHz  ${COL_24}■${RST}${DIM} 2.4GHz  ${COL_6G}■${RST}${DIM} 6GHz   "
    printf "${SIG_EX}███${RST}${DIM} Excellent  ${SIG_GD}██${RST}${DIM} Good  ${SIG_FA}█${RST}${DIM} Fair  ${SIG_PO}█${RST}${DIM} Poor${RST}\n\n"
}

# ── Connect helpers ───────────────────────────
_try_connect() {
    local ssid="$1" bssid="$2" pw="$3"
    local out rc=0

    if [[ -n "$bssid" && -n "$pw" ]]; then
        out=$(nmcli dev wifi connect "$ssid" bssid "$bssid" \
              password "$pw" ifname "$WIFI_IFACE" 2>&1) || rc=$?
    elif [[ -n "$bssid" ]]; then
        out=$(nmcli dev wifi connect "$ssid" bssid "$bssid" \
              ifname "$WIFI_IFACE" 2>&1) || rc=$?
    elif [[ -n "$pw" ]]; then
        out=$(nmcli con up id "$ssid" 2>&1) || \
        out=$(nmcli dev wifi connect "$ssid" \
              password "$pw" ifname "$WIFI_IFACE" 2>&1) || rc=$?
    else
        out=$(nmcli con up id "$ssid" 2>&1) || \
        out=$(nmcli dev wifi connect "$ssid" \
              ifname "$WIFI_IFACE" 2>&1) || rc=$?
    fi

    if echo "$out" | grep -qi "successfully\|activated"; then
        echo -e "  ${G}✓ Connected to ${W}${BOLD}${ssid}${RST}"
        return 0
    fi
    echo -e "  ${R}✗${RST} ${DIM}${out}${RST}"
    return 1
}
_connect_by_idx() {
    local idx="$1"
    local ssid="${N_SSID[$idx]}"
    local bssid="${N_BSSID[$idx]}"
    local sec="${N_SECURITY[$idx]}"
    local freq="${N_FREQ[$idx]:-0}"
    local mhz="${freq//[^0-9]/}"

    echo
    echo -e "  Connecting to ${W}${BOLD}${ssid}${RST}  ${DIM}${bssid}${RST}"

    # Optional safety rule: keep this block enabled if you want to deny 5GHz joins.
    # if (( mhz >= 5000 )); then
    #     echo -e "  ${R}✗ 5GHz networks are disabled on this system.${RST}"
    #     return 1
    # fi

    # Refresh scan results to reduce stale BSSID/frequency data before connecting.
    nmcli dev wifi rescan >/dev/null 2>&1
    sleep 1

    # First attempt: connect without prompting. This uses saved credentials if present.
    nmcli dev wifi connect "$ssid" bssid "$bssid" ifname "$WIFI_IFACE" >/dev/null 2>&1

    if [[ $? -eq 0 ]]; then
        echo -e "  ${G}✓ Connected using saved profile${RST}"
    else
        # Prompt for password only when network security indicates one is needed.
        local pw=""

        if [[ -n "$sec" && "$sec" != "--" ]]; then
            echo -ne "  ${W}Password:${RST} "
            read -rs pw; echo
        fi

        if [[ -n "$pw" ]]; then
            nmcli dev wifi connect "$ssid" bssid "$bssid" \
                password "$pw" ifname "$WIFI_IFACE"
        else
            nmcli dev wifi connect "$ssid" ifname "$WIFI_IFACE"
        fi

        # fallback without BSSID
        if [[ $? -ne 0 ]]; then
            echo -e "  ${Y}Retrying (any 2.4GHz AP)...${RST}"

            if [[ -n "$pw" ]]; then
                nmcli dev wifi connect "$ssid" \
                    password "$pw" ifname "$WIFI_IFACE"
            else
                nmcli dev wifi connect "$ssid" \
                    ifname "$WIFI_IFACE"
            fi
        fi

        if [[ $? -ne 0 ]]; then
            echo -e "  ${R}✗ Connection failed${RST}"
            return 1
        fi
    fi

    # Lock settings on the active connection profile (not SSID) after a successful join.
    # This keeps future reconnections on 2.4GHz and preserves hardware MAC behavior.
    active_conn=$(nmcli -t -f NAME,DEVICE connection show --active \
        | grep ":$WIFI_IFACE" | cut -d: -f1)

    if [[ -n "$active_conn" ]]; then
        nmcli connection modify "$active_conn" wifi.band bg >/dev/null 2>&1
        nmcli connection modify "$active_conn" 802-11-wireless.cloned-mac-address permanent >/dev/null 2>&1

        if (( mhz < 5000 )); then
            echo -e "  ${G}✓ 2.4GHz Locked${RST}"
        fi
    fi

    do_scan
}
# ── Disconnect ────────────────────────────────
do_disconnect() {
    echo -e "\n  ${Y}Disconnecting...${RST}"
    nmcli dev disconnect "$WIFI_IFACE" 2>&1 \
        && echo -e "  ${G}✓ Disconnected${RST}" \
        || echo -e "  ${R}✗ Could not disconnect${RST}"
}

main() {
    if ! command -v nmcli &>/dev/null; then
        echo -e "${R}nmcli not found — install: sudo apt install network-manager${RST}"
        exit 1
    fi

    detect_iface
    banner
    do_scan

    while true; do
        banner
        do_list

        echo -e "  Enter a ${W}network number${RST} to connect, or:"
        echo -e "  ${W}r${RST} rescan   ${W}d${RST} disconnect   ${W}q${RST} quit"
        echo
        echo -ne "  ${W}›${RST} "
        read -r opt

        case "${opt,,}" in
            r)
                banner
                do_scan
                ;;
            d)
                do_disconnect
                sleep 1
                ;;
            q|quit|exit)
                echo -e "\n  ${DIM}Bye!${RST}\n"
                exit 0
                ;;
            ''|*[!0-9]*)
                echo -e "  ${R}Unknown option.${RST}"; sleep 1
                ;;
            *)
                if (( opt >= 1 && opt <= NET_COUNT )); then
                    _connect_by_idx $(( opt - 1 ))
                    echo -e "\n  ${DIM}Press Enter to continue...${RST}"; read -r
                else
                    echo -e "  ${R}✗ No network #${opt}.${RST}"; sleep 1
                fi
                ;;
        esac
    done
}

main "$@"