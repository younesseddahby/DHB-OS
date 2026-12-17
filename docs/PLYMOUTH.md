# Plymouth falcon splash — prepared, disabled

Theme files: `config/includes.chroot/usr/share/plymouth/themes/dhb/`
(`dhb.plymouth` + `dhb.script`). The hook still selects `spinner`.

Why disabled: an untested script theme can hang or black-screen boot,
and the logo.png it needs is a binary asset. Boot is the worst place
to discover a bug.

Enable steps (only after VM proof):
1. Copy `branding/falcon-mark-transparent.png` to
   `config/includes.chroot/usr/share/plymouth/themes/dhb/logo.png`
   (scale to ~320px wide first).
2. In a VM snapshot of the installed system:
   `sudo plymouth-set-default-theme -R dhb` then reboot twice,
   including one LUKS unlock if encrypted (password prompt must show).
3. Only then change the hook from `spinner` to `dhb` and rebuild ISO.
4. Fallback if anything looks wrong: `plymouth-set-default-theme -R spinner`.
