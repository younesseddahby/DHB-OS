# Announcement — DHB-OS v0.1.10-alpha

Draft for Youness to post where he chooses. Not published anywhere yet.
Honesty rules: alpha status up front, no unmeasured numbers, no hype,
no slogan (the falcon mark stands alone, per docs/BRANDING.md).
Updated 2026-12-22 to match the v0.1.10-alpha reality.

## English (full)

**DHB-OS v0.1.10-alpha — a light, tight Linux desktop, built in the open**

I've been building my own Linux distribution, and it now has a home:
https://dhb.eddahby.dev — download, screenshots, and a signed package
repository. Source is public: https://github.com/younesseddahby/DHB-OS

The idea: ship the essentials and nothing you didn't ask for. DHB-OS is
based on Debian 13 (trixie) with a minimal KDE Plasma desktop — Firefox
ESR, files, terminal, editor, and a software store (Debian + Flatpak).
No office suite, no email client, no media players, no games
preinstalled. At first boot, a Welcome app offers those as opt-in
bundles with sizes shown before anything installs. Skip them all and
the system stays exactly as clean as it installed. No ads, no
telemetry, no Snap.

The look is settled: WhiteSur-dark icons, Plasma style and window
decoration, Kvantum dark, blur behind the bars, Bibata Modern Ice
cursor, Oxygen sounds — a floating top bar and a smaller floating dock
that dodges full-size windows. The mark is a silver falcon head with a
deep-red eye on graphite. English is the default; Arabic is first-class
and selectable, including a right-to-left installer and desktop. My
own To Do app ships preinstalled in the dock.

Honest status: this is alpha software by one developer, and
v0.1.10-alpha is the first build that came out green after a run of
failed ones — the ISO is built by GitHub Actions from the public repo,
so everything is inspectable, and updates to DHB-OS's own packages
arrive through its signed APT repository. What is proven: it boots,
installs, and reaches the desktop in a virtual machine, and Wi-Fi
works on real hardware (my own laptop). What is not proven yet:
Bluetooth, audio, suspend, the Super-key dashboard on a fresh install,
and LUKS-encrypted installs still need a proper test round on real
hardware. There is no stable release yet.

If you try it, try it in a VM first, and tell me what breaks. That's
the most useful thing anyone can do at this stage.

## English (short, for social posts)

DHB-OS v0.1.10-alpha is out: my own Linux distro — Debian 13 + minimal
KDE Plasma, essentials only, everything else opt-in at first boot.
WhiteSur-dark look, silver falcon mark, no ads, no telemetry, no Snap.
EN default, AR first-class. Alpha — VM first, Wi-Fi proven on real
hardware, Bluetooth/audio still to prove.
https://dhb.eddahby.dev

## Arabic (short)

أصدرت النسخة التجريبية v0.1.10-alpha من توزيعتي الخاصة DHB-OS:
مبنية على Debian 13 مع سطح مكتب KDE Plasma خفيف، تأتي بالأساسيات
فقط — متصفح، ملفات، طرفية، محرر — وكل شيء آخر اختياري عند أول
تشغيل. مظهر WhiteSur الداكن وعلامة الصقر الفضي. بدون إعلانات،
بدون تتبع، بدون Snap. الإنجليزية افتراضية والعربية لغة أساسية.
ما تزال ألفا: جرّبها في آلة افتراضية أولاً؛ الواي فاي مُجرَّب على
جهاز حقيقي، والبلوتوث والصوت لم يُثبتا بعد.
https://dhb.eddahby.dev

## Before posting (checklist)

- [ ] Old GitHub key/token revoked (the purged `key` file) — still open
- [x] Website live at https://dhb.eddahby.dev with download + signed APT
- [x] v0.1.10-alpha ISO build green in GitHub Actions
- [ ] Fresh-install VM test of v0.1.10-alpha (Super key, LUKS) — pending
- [ ] Screenshots attached are from real runs — never mocks
- [ ] Repo description + topics applied (docs/REPO-METADATA.md)
