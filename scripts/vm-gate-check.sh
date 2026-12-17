#!/bin/sh
# DHB-OS VM gate check — run INSIDE the installed VM (not live session).
# Prints PASS/FAIL per check + measurements. Paste the whole output back.
#   sh vm-gate-check.sh
set -u
pass=0; fail=0
ok()   { echo "PASS: $1"; pass=$((pass+1)); }
bad()  { echo "FAIL: $1"; fail=$((fail+1)); }
info() { echo "INFO: $1"; }

echo "== DHB-OS VM gate check =="
info "hostname: $(hostname 2>/dev/null)"
info "os-release: $(grep -E '^(PRETTY_NAME|ID)=' /etc/os-release 2>/dev/null | tr '\n' ' ')"

# Live leftovers must be absent on installed system.
if id dhb >/dev/null 2>&1; then bad "live user 'dhb' still exists"; else ok "no live user 'dhb'"; fi
for p in live-boot live-config user-setup calamares; do
	if dpkg -s "$p" >/dev/null 2>&1; then bad "live package installed: $p"; else ok "live package absent: $p"; fi
done
if grep -qs 'boot=live' /proc/cmdline; then bad "running live session (boot=live)"; else ok "not a live session"; fi

# Core identity / apps.
for f in /usr/local/bin/dhb-welcome /usr/share/wallpapers/dhb/default.jpg \
         /usr/share/wallpapers/dhb/login.jpg; do
	if [ -f "$f" ]; then ok "present: $f"; else bad "missing: $f"; fi
done
[ -x /usr/local/bin/dhb-welcome ] && ok "dhb-welcome executable" || bad "dhb-welcome not executable"
for p in plasma-desktop sddm firefox-esr network-manager pipewire upower; do
	if dpkg -s "$p" >/dev/null 2>&1; then ok "package installed: $p"; else bad "package missing: $p"; fi
done
if dpkg -s snapd >/dev/null 2>&1; then bad "snapd installed (must never ship)"; else ok "no snapd"; fi

# Welcome marker behavior.
if [ -f "$HOME/.config/dhb-welcome-done" ]; then
	ok "Welcome marker present (ran once, will not reappear)"
else
	info "Welcome marker absent (Welcome has not completed yet)"
fi

# Arabic support.
if fc-list 2>/dev/null | grep -qi 'noto.*arabic\|noto.*naskh'; then
	ok "Arabic font present"
else
	bad "Arabic font not found in fc-list"
fi
if locale -a 2>/dev/null | grep -qi '^ar_'; then ok "Arabic locale generated"; else info "no ar_* locale generated yet"; fi
if dpkg -s hunspell-ar >/dev/null 2>&1; then ok "hunspell-ar installed"; else info "hunspell-ar not installed (older ISO)"; fi

# Measurements.
info "idle RAM:"; free -h 2>/dev/null | sed 's/^/  /'
info "installed size (root fs):"; df -h / 2>/dev/null | sed 's/^/  /'
info "package count: $(dpkg -l 2>/dev/null | grep -c '^ii')"
info "kernel: $(uname -r)"

echo "== RESULT: $pass passed, $fail failed =="
[ "$fail" -eq 0 ]
