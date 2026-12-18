#!/bin/sh
# DHB-OS control center state probe (Phase C).
#
# Prints one key=value line per fact for main.qml to parse. Every
# backend is a tool the core install already ships: busctl (systemd)
# for UPower / PowerDevil / MPRIS, wpctl (wireplumber) for volume,
# nmcli (network-manager), bluetoothctl (bluez), kreadconfig6
# (kconfig, via plasma-workspace), /proc for RAM/CPU/network counters.
# No new packages.
#
# Degradation contract: missing hardware or a missing daemon yields
# the "absent" value for that fact (0 / -1 / empty), never an error
# line, never stderr, exit status always 0. A VM with no battery,
# no Wi-Fi and no Bluetooth is a normal case, not a failure.
# Invoked as `sh probe.sh` by the plasmoid, so the exec bit does
# not matter (the .deb builder normalises file modes).

# Print key=value with the value flattened to a single line.
emit() {
    _v=$(printf '%s' "$2" | tr '\n\r' '  ')
    printf '%s=%s\n' "$1" "$_v"
}

# --- Identity -------------------------------------------------------
# Greeting name: first name of a real user only. Generic accounts
# (live session, installer leftovers, root) emit an empty
# display_name so main.qml greets "Hi there" instead of
# "Hi DHB-OS Live" (2026-12-18, same bug class as To Do greeting).
user=$(id -un 2>/dev/null)
gecos=$(getent passwd "$user" 2>/dev/null | cut -d: -f5 | cut -d, -f1)
[ -n "$gecos" ] || gecos=$user
case $user in
    live|dhb|user|debian|root) gecos="" ;;
esac
case $gecos in
    "DHB-OS Live"|"Debian Live user"|live|dhb|user|debian|root) gecos="" ;;
esac
# First name only ("Ahmed Benali" -> "Ahmed").
display_name=$(printf '%s' "$gecos" | cut -d' ' -f1)
emit user "$user"
emit display_name "$display_name"

# --- Battery (UPower, system bus) -----------------------------------
# Enumerate devices, keep the first present battery (Type 2).
batt_present=0; batt_pct=-1; batt_state=unknown
devices=$(timeout 2 busctl --system call org.freedesktop.UPower \
    /org/freedesktop/UPower org.freedesktop.UPower EnumerateDevices \
    2>/dev/null | grep -o '"[^"]*"' | tr -d '"')
for dev in $devices; do
    type=$(timeout 2 busctl --system get-property org.freedesktop.UPower \
        "$dev" org.freedesktop.UPower.Device Type 2>/dev/null | awk '{print $2}')
    [ "$type" = "2" ] || continue
    present=$(timeout 2 busctl --system get-property org.freedesktop.UPower \
        "$dev" org.freedesktop.UPower.Device IsPresent 2>/dev/null | awk '{print $2}')
    [ "$present" = "true" ] || continue
    batt_present=1
    batt_pct=$(timeout 2 busctl --system get-property org.freedesktop.UPower \
        "$dev" org.freedesktop.UPower.Device Percentage 2>/dev/null | awk '{printf "%d", $2}')
    state=$(timeout 2 busctl --system get-property org.freedesktop.UPower \
        "$dev" org.freedesktop.UPower.Device State 2>/dev/null | awk '{print $2}')
    case $state in
        1) batt_state=charging ;;
        2) batt_state=discharging ;;
        3) batt_state=empty ;;
        4) batt_state=full ;;
        5) batt_state=charging ;;    # pending charge
        6) batt_state=discharging ;; # pending discharge
        *) batt_state=unknown ;;
    esac
    break
done
emit batt_present "$batt_present"
emit batt_pct "$batt_pct"
emit batt_state "$batt_state"

# --- Brightness (PowerDevil D-Bus) ----------------------------------
# brightnessMax <= 0 or a failed call means no controllable
# backlight (typical VM): report -1 and the slider hides.
bright_pct=-1; bright_raw=-1; bright_max=-1
bmax=$(timeout 2 busctl --user get-property org.kde.Solid.PowerManagement \
    /org/kde/Solid/PowerManagement/Actions/BrightnessControl \
    org.kde.Solid.PowerManagement.Actions.BrightnessControl brightnessMax \
    2>/dev/null | awk '{print $2}')
case $bmax in
    ''|*[!0-9-]*) bmax=-1 ;;
esac
if [ "$bmax" -gt 0 ] 2>/dev/null; then
    braw=$(timeout 2 busctl --user get-property org.kde.Solid.PowerManagement \
        /org/kde/Solid/PowerManagement/Actions/BrightnessControl \
        org.kde.Solid.PowerManagement.Actions.BrightnessControl brightness \
        2>/dev/null | awk '{print $2}')
    case $braw in
        ''|*[!0-9-]*) braw=-1 ;;
    esac
    if [ "$braw" -ge 0 ] 2>/dev/null; then
        bright_raw=$braw
        bright_max=$bmax
        bright_pct=$((braw * 100 / bmax))
    fi
fi
emit bright_pct "$bright_pct"
emit bright_raw "$bright_raw"
emit bright_max "$bright_max"

# --- Volume (PipeWire via wpctl) ------------------------------------
vol_pct=-1; vol_muted=0
vol=$(timeout 2 wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
if [ -n "$vol" ]; then
    vol_pct=$(printf '%s' "$vol" | awk '{printf "%d", $2 * 100}')
    case $vol in *MUTED*) vol_muted=1 ;; esac
fi
emit vol_pct "$vol_pct"
emit vol_muted "$vol_muted"

# --- RAM / CPU / network counters (/proc) ---------------------------
# CPU and network are raw counters; main.qml diffs two samples.
mem_pct=-1
if [ -r /proc/meminfo ]; then
    mem_pct=$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2}
        END{ if (t>0) printf "%d", (t-a)*100/t; else print -1 }' /proc/meminfo)
fi
emit mem_pct "$mem_pct"

cpu_total=0; cpu_idle=0
if [ -r /proc/stat ]; then
    set -- $(awk '/^cpu /{print $2,$3,$4,$5,$6,$7,$8,$9}' /proc/stat)
    if [ $# -eq 8 ]; then
        cpu_total=$(($1 + $2 + $3 + $4 + $5 + $6 + $7 + $8))
        cpu_idle=$(($4 + $5))
    fi
fi
emit cpu_total "$cpu_total"
emit cpu_idle "$cpu_idle"

net_rx=0; net_tx=0
if [ -r /proc/net/dev ]; then
    set -- $(awk -F: 'NR>2 {gsub(/ /,"",$1); if ($1!="lo") {split($2,f," "); rx+=f[1]; tx+=f[9]}}
        END{printf "%.0f %.0f", rx, tx}' /proc/net/dev)
    net_rx=${1:-0}; net_tx=${2:-0}
fi
emit net_rx "$net_rx"
emit net_tx "$net_tx"

# --- Network (NetworkManager via nmcli) -----------------------------
net_present=0; net_connected=0; net_name=""; net_type=none
wifi_present=0; wifi_on=0
if command -v nmcli >/dev/null 2>&1; then
    devices=$(timeout 2 nmcli -t -f TYPE,STATE,CONNECTION device status 2>/dev/null)
    if [ -n "$devices" ]; then
        # First connected non-loopback device wins for the tile label.
        parsed=$(printf '%s\n' "$devices" | awk -F: '
            $1=="wifi" { wifi=1 }
            $1!="loopback" && $1!="" { present=1 }
            $2 ~ /^connected/ && !found && $1!="loopback" {
                found=1; ctype=$1; cname=$3
                for (i=4;i<=NF;i++) cname=cname":"$i
            }
            END { printf "%d %d %d %s %s", present, wifi, found,
                  (ctype==""?"none":ctype), cname }')
        net_present=$(printf '%s' "$parsed" | cut -d' ' -f1)
        wifi_present=$(printf '%s' "$parsed" | cut -d' ' -f2)
        net_connected=$(printf '%s' "$parsed" | cut -d' ' -f3)
        net_type=$(printf '%s' "$parsed" | cut -d' ' -f4)
        net_name=$(printf '%s' "$parsed" | cut -d' ' -f5-)
        case $net_type in
            wifi|ethernet) ;;
            none) ;;
            *) net_type=other ;;
        esac
    fi
    radio=$(timeout 2 nmcli radio wifi 2>/dev/null)
    [ "$radio" = "enabled" ] && wifi_on=1
fi
emit net_present "$net_present"
emit net_connected "$net_connected"
emit net_type "$net_type"
emit net_name "$net_name"
emit wifi_present "$wifi_present"
emit wifi_on "$wifi_on"

# --- Bluetooth (bluez via bluetoothctl) -----------------------------
bt_present=0; bt_on=0
if command -v bluetoothctl >/dev/null 2>&1; then
    show=$(timeout 2 bluetoothctl show 2>/dev/null)
    case $show in
        *Controller*)
            bt_present=1
            case $show in *"Powered: yes"*) bt_on=1 ;; esac
            ;;
    esac
fi
emit bt_present "$bt_present"
emit bt_on "$bt_on"

# --- Night Color (kwinrc, the config KWin itself reads) -------------
night_avail=0; night_on=0
if command -v kreadconfig6 >/dev/null 2>&1; then
    night_avail=1
    active=$(timeout 2 kreadconfig6 --file kwinrc --group NightColor \
        --key Active --default false 2>/dev/null)
    [ "$active" = "true" ] && night_on=1
fi
emit night_avail "$night_avail"
emit night_on "$night_on"

# --- Media (MPRIS, session bus) -------------------------------------
# Pick a Playing player first, then Paused, then any. Metadata is
# passed through as busctl JSON; main.qml extracts title/artist
# defensively, so odd player metadata can never break the probe.
media_player=""; media_status=""; media_identity=""; media_json=""
players=$(timeout 2 busctl --user list --no-legend 2>/dev/null \
    | awk '$1 ~ /^org\.mpris\.MediaPlayer2\./ {print $1}')
for want in Playing Paused Stopped; do
    [ -n "$media_player" ] && break
    for p in $players; do
        status=$(timeout 2 busctl --user get-property "$p" \
            /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player \
            PlaybackStatus 2>/dev/null | sed -n 's/^s "\(.*\)"$/\1/p')
        if [ "$status" = "$want" ]; then
            media_player=$p
            media_status=$status
            break
        fi
    done
done
if [ -n "$media_player" ]; then
    media_identity=$(timeout 2 busctl --user get-property "$media_player" \
        /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2 Identity \
        2>/dev/null | sed -n 's/^s "\(.*\)"$/\1/p')
    media_json=$(timeout 2 busctl --user --json=short get-property \
        "$media_player" /org/mpris/MediaPlayer2 \
        org.mpris.MediaPlayer2.Player Metadata 2>/dev/null)
fi
emit media_player "$media_player"
emit media_status "$media_status"
emit media_identity "$media_identity"
emit media_json "$media_json"

exit 0
