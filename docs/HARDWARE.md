# Hardware — Phase 5 prep (2026-12-17)

Status: preparation only. No real-hardware test has run; gate needs
live USB tests on spare machines, never the main ThinkPad first.

## Firmware coverage audit (trixie indexes, core list)

Present in core: Intel Wi-Fi (`firmware-iwlwifi`), Intel graphics +
misc, Realtek, Broadcom (`firmware-brcm80211`), MediaTek, Atheros
(+ ath9k-htc, carl9170), SOF audio (`firmware-sof-signed`),
`firmware-misc-nonfree`, Intel + AMD microcode.

Gap found and fixed in this prep: **`firmware-amd-graphics` was
missing** — AMD GPUs would have fallen back to basic modesetting.
`firmware-linux-nonfree` in the list is only a metapackage; with
recommends off it pulls almost nothing by itself. Lesson recorded:
metapackages do not count as coverage.

Deliberately not in core (size): NVIDIA firmware
(`firmware-nvidia-graphics`, ~39 MB download), Broadcom legacy
b43, QLogic/Cavium server NICs, Qualcomm SoC. Add only with a
hardware report proving need.

## NVIDIA path (documented, untested)

- Default: nouveau (in-kernel) + Mesa — desktop works, no setup.
- Proprietary driver: user installs `nvidia-driver` from non-free
  (already enabled in apt sources) via Discover or
  `sudo apt install nvidia-driver`, then reboots. DKMS builds the
  module; Secure Boot machines need MOK enrollment — document the
  prompt honestly when tested, do not promise it works until proven.
- Not preinstalled: ~42 MB kernel DKMS + firmware, and it would
  break the light promise for everyone without NVIDIA hardware.

## Power defaults

- `power-profiles-daemon` + PowerDevil in core; `upower` added in
  Phase 1 (battery reporting was silently missing before).
- Default profile: balanced (daemon default). No TLP (conflicts
  with power-profiles-daemon; one power manager only).
- To verify on hardware: idle drain, suspend/resume, lid close,
  brightness keys, battery percentage sanity vs `upower -d`.

## Live USB hardware checklist (per machine)

Boot the live USB, do not install yet. Record machine model, CPU,
GPU, Wi-Fi chip (`lspci -nnk`), then check:

- [ ] Wi-Fi connects (2.4 + 5 GHz), survives suspend
- [ ] Bluetooth pairs; Bluetooth **audio** plays (libspa-0.2-bluetooth)
- [ ] Speakers + headphone jack + microphone
- [ ] Camera in a test app
- [ ] Suspend/resume x3, lid close/open
- [ ] Brightness keys, volume keys, other fn keys
- [ ] Battery % shown and plausible; charging state correct
- [ ] Touchpad gestures, external mouse, external display (HDMI/DP)
- [ ] Idle RAM after settling (`free -h`), fan noise sanity

Capture a report for the record:

```sh
{ hostnamectl; lspci -nnk; lsusb; upower -d; free -h; \
  journalctl -b -p warning --no-pager | tail -50; } > dhb-hw-report.txt
```

Gate: one report per machine; blockers fixed or listed honestly in
known limitations before any public release.
