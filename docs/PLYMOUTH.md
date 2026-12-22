# Plymouth falcon splash — prepared, disabled, gated

Status 2026-12-22: theme complete, **not enabled anywhere**.
The ISO hook still selects `spinner`; no postinst touches the
default theme. Enabling is a human step after the VM proof
below. Boot is the worst place to discover a bug, and an
encrypted boot with a blind passphrase prompt looks like a hang.

## What ships now

- Theme: `config/includes.chroot/usr/share/plymouth/themes/dhb/`
  (`dhb.plymouth` + `dhb.script`), in dhb-branding.
- `dhb.script` is a complete script theme: falcon on graphite
  plus the callbacks a script theme must supply itself —
  `SetDisplayPasswordFunction` (LUKS prompt + bullets),
  `SetDisplayQuestionFunction`, `SetDisplayNormalFunction`,
  `SetMessageFunction`. Without the password callback Plymouth
  collects the passphrase but draws nothing. ASCII only (the
  initramfs runs in the C locale).
- `logo.png` (320px falcon) is **generated**, not committed:
  dhb-branding postinst and the ISO hook render it from
  `branding/falcon-mark-transparent.png`. Generating the logo
  does not enable the theme.
- Helper `/usr/local/bin/dhb-plymouth` (dhb-branding):
  - `dhb-plymouth status` — current theme, enabled or not, and
    readiness, no root. Readiness is the same check enable
    enforces (theme files, `logo.png`, password callback,
    plymouth tool present), with each missing piece named —
    status never says "ready" for a theme enable would refuse.
  - `pkexec dhb-plymouth enable` — refuses with the named
    problems if not ready; else `plymouth-set-default-theme -R
    dhb` (rebuilds initramfs). Success is only claimed when
    that command (rebuild included) actually succeeds; on
    failure it exits non-zero and points at `disable`.
  - `pkexec dhb-plymouth disable` — back to `spinner`, `-R`,
    same honest failure reporting. This is also the recovery
    command.
  - Helper logic verified 2026-12-22 against a fake theme dir +
    fake `plymouth-set-default-theme` (ready status, forced
    enable/disable failure exits non-zero, missing logo named
    and refused). That proves the helper, **not** the splash:
    the VM gate below is still the only proof that counts.

## Enable path (only after proof)

1. VM snapshot proof below passes, recorded with screenshots.
2. Only then decide the default: either keep opt-in via
   `dhb-plymouth enable`, or flip the ISO hook from `spinner`
   to `dhb` in its own commit with the proof attached.
3. Never enable from postinst/APT update: an update must not
   change what an encrypted boot looks like unannounced.

## VM snapshot test (the gate)

Use a throwaway VM, snapshot before enabling. For each case:
`pkexec dhb-plymouth enable`, reboot twice, screenshot.

- [ ] Plain install (ext4, no LUKS): falcon splash on boot and
      shutdown, no hang, SDDM appears; Esc shows boot messages
      and returns.
- [ ] LUKS automated install (LUKS1, GRUB unlock): prompt
      visible, bullets grow per keystroke, backspace shrinks
      them without ghost pixels, wrong passphrase re-prompts,
      correct one boots.
- [ ] LUKS manual/LUKS2 (initramfs unlock): same prompt checks
      at the Plymouth stage.
- [ ] Arabic locale install: prompt text renders (no tofu);
      passphrase typing unaffected.
- [ ] Recovery drill: from a TTY/live session,
      `pkexec dhb-plymouth disable` (or
      `plymouth-set-default-theme -R spinner`) restores spinner
      boot. Record exact steps that worked.
- [ ] `dhb-plymouth status` before/after matches reality.

Fail = stay on spinner, fix script, retest from snapshot.
Pass on plain but fail on LUKS = still stay disabled; LUKS is
the case that matters.

## Control Center toggle — design, gated (not built)

Not added 2026-12-22: the plasmoid QML cannot be verified
without a Plasma session, and a boot-splash switch does not
belong in quick settings before the splash itself is proven.
When the gate above passes, the clean shape is:

- probe.sh emits `plymouth_theme` (from `dhb-plymouth status`)
  and `plymouth_ready`; tile hides when not ready.
- Tile tap → confirm dialog (EN/AR strings in the existing
  table) warning a reboot is needed and naming the fallback,
  then `pkexec dhb-plymouth enable|disable` via the existing
  executable engine; state re-probed after.
- No new polkit action needed for v1: pkexec's default
  auth_admin prompt is the right friction for a boot change.
  A dedicated `me.eddahby.dhb.plymouth` polkit action naming
  the helper is the polish step if the prompt text matters.
