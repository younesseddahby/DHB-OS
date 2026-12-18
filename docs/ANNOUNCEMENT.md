# Announcement draft — DHB-OS goes public (alpha)

Draft for Youness to post where he chooses. Not published anywhere yet.
Honesty rules: alpha status up front, no unmeasured numbers, no hype.

## English (full)

**DHB-OS is public — an alpha, built in the open**

I've been building my own Linux distribution, and the repository is now
public: https://github.com/younesseddahby/DHB-OS

The idea: a light, tight desktop that ships with the essentials and
nothing you didn't ask for. It's based on Debian stable with a minimal
KDE Plasma desktop — Firefox ESR, files, terminal, editor, and a
software store (Debian + Flatpak). No office suite, no email client, no
media players, no games preinstalled. At first boot, a Welcome app
offers those as opt-in bundles with sizes shown before anything
installs. Skip them all and the system stays exactly as clean as it
installed. No ads, no telemetry, no Snap. English and Arabic are
first-class, including a right-to-left installer and desktop.

Honest status: this is alpha software by one developer. It boots,
installs, and reaches the desktop in a virtual machine — that's proven.
Real-hardware testing has barely begun, and there's no stable release
yet. The ISO is built by GitHub Actions from the public repo, so
everything is inspectable: every package in the core is named
explicitly, and the rules a package must pass to enter the core are
written down in the repo.

If you try it, try it in a VM first, and tell me what breaks. That's
the most useful thing anyone can do at this stage.

## English (short, for social posts)

I built my own Linux distro. DHB-OS: Debian stable + minimal KDE
Plasma, essentials only, everything else opt-in at first boot. No ads,
no telemetry, no Snap. EN/AR first-class. It's alpha — VM first.
Repo is public: https://github.com/younesseddahby/DHB-OS

## Arabic (short)

بنيت توزيعة لينكس خاصة بي، والآن أصبحت عامة: DHB-OS مبنية على Debian
المستقرة مع سطح مكتب KDE Plasma خفيف. تأتي بالأساسيات فقط — متصفح،
ملفات، طرفية، محرر — وكل شيء آخر اختياري عند أول تشغيل. بدون إعلانات،
بدون تتبع، بدون Snap. الإنجليزية والعربية لغتان أساسيتان. ما تزال في
مرحلة ألفا، فجرّبها في آلة افتراضية أولاً:
https://github.com/younesseddahby/DHB-OS

## Before posting (checklist)

- [ ] Old GitHub key/token revoked (the purged `key` file)
- [ ] Website live (GitHub Pages enabled on `site/`) or announcement
      links only to the repo
- [ ] Latest CI ISO build green, so the Actions route in the text works
- [ ] Screenshots, if attached, are from real VM runs — never mocks
