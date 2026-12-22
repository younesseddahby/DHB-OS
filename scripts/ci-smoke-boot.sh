#!/bin/sh
# Headless QEMU smoke boot of a built DHB-OS ISO: proves live autologin
# in CI before anyone spends bandwidth downloading the ISO. This is the
# gate for the first ISO's failure (no live user, SDDM password screen).
#
# Usage: sh scripts/ci-smoke-boot.sh <iso> [artifact-dir]
# Artifacts (default ./smoke-artifacts): serial.log, screenshot.ppm,
# qemu.log. Exit 0 only if the in-ISO dhb-smoke.service prints
# DHB-SMOKE-SEEDS-OK (Meta seed, dock Settings id, GRUB DHB-OS,
# Plymouth not default, main edition) and DHB-SMOKE-OK on the
# serial port AND the final screenshot is present and non-blank.
# Missing marker, FAIL marker, timeout, dead QEMU, or
# blank/missing screenshot all exit 1. Usage/dependency errors exit 2.
# An ISO built before the seeds marker existed fails here on
# purpose: rebuild, do not relax the gate.
#
# Route: kernel+initrd are extracted from the ISO and booted directly
# (qemu -kernel/-initrd/-append) with the ISO attached as CD-ROM, so
# live-boot finds the live medium exactly as on real media, while we
# control the command line (dhb.smoke=1, serial console, no quiet/
# splash). Boot entries themselves are proven by scripts/verify-iso.sh.
#
# Env: DHB_SMOKE_TIMEOUT seconds (default 600 with KVM, 1500 TCG),
# DHB_SMOKE_MEMORY_MB (4096), DHB_SMOKE_CPUS (4),
# DHB_SMOKE_VNC_DISPLAY (99, localhost only),
# DHB_SMOKE_VGA (virtio; std is the fallback if a runner's screendump
# of the Wayland session comes back blank),
# DHB_SMOKE_SCREENSHOT_TIMEOUT seconds to wait/retry for a non-blank
# frame after DHB-SMOKE-OK (default 120; compositor first frame can
# lag the marker, a truly blank display still fails after retries).
set -u

iso=${1:-}
outdir=${2:-smoke-artifacts}
[ -n "$iso" ] && [ -f "$iso" ] || {
	echo "usage: sh scripts/ci-smoke-boot.sh <iso> [artifact-dir]" >&2; exit 2; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || {
	echo "SMOKE FAILED: qemu-system-x86_64 not installed" >&2; exit 2; }
command -v xorriso >/dev/null 2>&1 || {
	echo "SMOKE FAILED: xorriso not installed" >&2; exit 2; }

memory_mb=${DHB_SMOKE_MEMORY_MB:-4096}
cpus=${DHB_SMOKE_CPUS:-4}
vnc_display=${DHB_SMOKE_VNC_DISPLAY:-99}
vga=${DHB_SMOKE_VGA:-virtio}
case "$vga" in
	virtio|std|cirrus|qxl) ;;
	*) echo "SMOKE FAILED: bad DHB_SMOKE_VGA '$vga'" >&2; exit 2 ;;
esac
for value in "$memory_mb" "$cpus" "$vnc_display"; do
	case "$value" in
		''|*[!0-9]*) echo "SMOKE FAILED: numeric env expected, got '$value'" >&2; exit 2 ;;
	esac
done

# KVM when the runner exposes it (privileged container), else TCG with
# a much longer default timeout: emulated KDE boot is slow, not broken.
if [ -w /dev/kvm ]; then
	accel_args="-accel kvm -cpu host"
	default_timeout=600
	accel_name=kvm
else
	accel_args="-accel tcg,thread=multi -cpu qemu64"
	default_timeout=1500
	accel_name=tcg
fi
timeout_seconds=${DHB_SMOKE_TIMEOUT:-$default_timeout}
screenshot_timeout=${DHB_SMOKE_SCREENSHOT_TIMEOUT:-120}
case "$screenshot_timeout" in
	''|*[!0-9]*) echo "SMOKE FAILED: bad DHB_SMOKE_SCREENSHOT_TIMEOUT '$screenshot_timeout'" >&2; exit 2 ;;
esac
case "$timeout_seconds" in
	''|*[!0-9]*|0) echo "SMOKE FAILED: bad DHB_SMOKE_TIMEOUT '$timeout_seconds'" >&2; exit 2 ;;
esac

mkdir -p "$outdir" || exit 2
outdir=$(cd "$outdir" && pwd)
iso=$(cd "$(dirname "$iso")" && pwd)/$(basename "$iso")
serial_log="$outdir/serial.log"
screenshot="$outdir/screenshot.ppm"
qemu_log="$outdir/qemu.log"
: > "$serial_log"; : > "$qemu_log"; rm -f "$screenshot"

workdir=$(mktemp -d /tmp/dhb-smoke.XXXXXX) || exit 2
monitor_sock="$workdir/monitor.sock"
qemu_pid=""
cleanup() {
	if [ -n "$qemu_pid" ] && kill -0 "$qemu_pid" 2>/dev/null; then
		kill "$qemu_pid" 2>/dev/null || true
		sleep 2
		kill -9 "$qemu_pid" 2>/dev/null || true
	fi
	rm -rf "$workdir"
}
trap cleanup EXIT INT TERM

# Extract kernel/initrd from the ISO (same paths verify-iso.sh asserts).
for payload in vmlinuz initrd.img; do
	xorriso -osirrox on -indev "$iso" \
		-extract "/live/$payload" "$workdir/$payload" >/dev/null 2>&1 || {
		echo "SMOKE FAILED: cannot extract /live/$payload from $iso" >&2; exit 1; }
done

append="boot=live components username=dhb hostname=dhb-os dhb.smoke=1"
# plymouth.enable=0 is deliberate: smoke proves autologin + seeds,
# not the splash. The Plymouth gate (falcon present, spinner stays
# default) is asserted from config by dhb-smoke-check, and visually
# only in the VM snapshot proof (docs/PLYMOUTH.md).
append="$append console=tty0 console=ttyS0,115200 loglevel=7 plymouth.enable=0"

echo "smoke boot: $iso (accel=$accel_name memory=${memory_mb}MB cpus=$cpus timeout=${timeout_seconds}s)"
# shellcheck disable=SC2086
qemu-system-x86_64 \
	-name dhb-smoke \
	-machine q35 $accel_args \
	-m "$memory_mb" -smp "$cpus" \
	-kernel "$workdir/vmlinuz" -initrd "$workdir/initrd.img" \
	-append "$append" \
	-cdrom "$iso" -boot order=d \
	-vga "$vga" -vnc "127.0.0.1:$vnc_display" \
	-netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
	-serial "file:$serial_log" \
	-monitor "unix:$monitor_sock,server,nowait" \
	-no-reboot -pidfile "$workdir/qemu.pid" \
	>>"$qemu_log" 2>&1 &
qemu_pid=$!

screendump() {
	# HMP screendump over the monitor socket; python3 is in the CI
	# build-tools step. Failure leaves any previous screenshot in place.
	command -v python3 >/dev/null 2>&1 || return 1
	python3 - "$monitor_sock" "$screenshot" <<'PY' 2>/dev/null
import socket, sys, time
sock_path, shot = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(sock_path)
time.sleep(0.3)
s.sendall(("screendump %s\n" % shot).encode())
time.sleep(0.5)
s.close()
PY
}

screenshot_nonblank() {
	[ -s "$screenshot" ] || return 1
	command -v python3 >/dev/null 2>&1 || return 1
	python3 - "$screenshot" <<'PYEOF'
import sys
data = open(sys.argv[1], "rb").read()
parts, idx, fields = data, 0, []
while len(fields) < 4:
    while idx < len(parts) and chr(parts[idx]) in " \t\r\n":
        idx += 1
    if parts[idx:idx+1] == b"#":
        while idx < len(parts) and parts[idx] not in b"\r\n":
            idx += 1
        continue
    start = idx
    while idx < len(parts) and chr(parts[idx]) not in " \t\r\n":
        idx += 1
    fields.append(parts[start:idx])
idx += 1
if fields[0] != b"P6":
    sys.exit(1)
raster = parts[idx:]
if len(raster) < 3000:
    sys.exit(1)
sample = raster[::997]
colors = {}
for i in range(0, len(sample) - 2, 3):
    px = sample[i:i+3]
    colors[px] = colors.get(px, 0) + 1
total = sum(colors.values())
dominant = max(colors.values()) / total if total else 1
sys.exit(0 if len(colors) >= 4 and dominant < 0.995 else 1)
PYEOF
}

result=""
elapsed=0
last_dump=-30
while [ "$elapsed" -lt "$timeout_seconds" ]; do
	if grep -aq 'DHB-SMOKE-OK' "$serial_log"; then result=ok; break; fi
	if grep -aq 'DHB-SMOKE-FAIL' "$serial_log"; then result=fail-marker; break; fi
	if ! kill -0 "$qemu_pid" 2>/dev/null; then result=qemu-died; break; fi
	if [ $((elapsed - last_dump)) -ge 30 ]; then
		screendump || true
		last_dump=$elapsed
	fi
	sleep 5
	elapsed=$((elapsed + 5))
done
[ -n "$result" ] || result=timeout
# DHB-SMOKE-OK alone is no longer enough: the seed guards must have
# passed inside the image too (emitted just before the OK marker).
if [ "$result" = ok ] && ! grep -aq 'DHB-SMOKE-SEEDS-OK' "$serial_log"; then
	result=seeds-marker-missing
fi

# Final screenshot: on success the marker can precede the compositor
# first frame (run 8: DHB-SMOKE-OK with a blank screendump), so retry
# until non-blank up to screenshot_timeout. Still blank after retries
# is a real failure below. On failure capture whatever is on screen.
if kill -0 "$qemu_pid" 2>/dev/null; then
	if [ "$result" = ok ]; then
		shot_elapsed=0
		while :; do
			screendump || true
			sleep 1
			if screenshot_nonblank; then break; fi
			[ "$shot_elapsed" -ge "$screenshot_timeout" ] && break
			kill -0 "$qemu_pid" 2>/dev/null || break
			sleep 9
			shot_elapsed=$((shot_elapsed + 10))
			echo "smoke: screenshot still blank, retrying (${shot_elapsed}s/${screenshot_timeout}s)"
		done
	else
		screendump || true
		sleep 1
	fi
fi

echo "--- serial tail ---"
tail -n 30 "$serial_log" 2>/dev/null | tr -d '\r'
echo "--- end serial tail (full log: $serial_log) ---"

# Screenshot must exist and be non-blank; a marker alone is not proof
# anyone could look at, and a blank frame is how a dead display hides.
screenshot_state=missing
if [ -s "$screenshot" ]; then
	screenshot_state=present
	if command -v python3 >/dev/null 2>&1; then
		if screenshot_nonblank; then screenshot_state=non-blank; else screenshot_state=blank; fi
	fi
fi
echo "smoke result=$result elapsed=${elapsed}s screenshot=$screenshot_state ($screenshot)"

case "$result:$screenshot_state" in
	ok:non-blank|ok:present)
		echo "SMOKE BOOT: PASS (DHB-SMOKE-SEEDS-OK + DHB-SMOKE-OK, screenshot $screenshot_state)"
		exit 0 ;;
	ok:*)
		echo "SMOKE BOOT: FAIL (marker OK but screenshot $screenshot_state)" >&2
		exit 1 ;;
	*)
		echo "SMOKE BOOT: FAIL ($result; see $serial_log and $screenshot)" >&2
		exit 1 ;;
esac
