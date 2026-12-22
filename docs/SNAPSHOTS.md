# Btrfs snapshots (snapper) — design, gated, not enabled

Status 2026-12-22: **design only**. Nothing here is wired into
the installer. Decision recorded: **ext4 stays the erase-disk
default; btrfs is a selectable bonus** for users who choose it,
and snapshots (when built) are a btrfs-only extra — never a
reason to flip the default inside snapshot work. The default is
pinned with that reasoning in `partition.conf` itself. Snapper
is not in the core package list (`btrfs-progs` is), and no
`mount.conf` override ships (verified 2026-12-22: no snapper or
mount.conf anywhere under `config/` or `packaging/`). Enabling
blind would risk the one flow that must never break — install +
first boot — for a feature that only matters after an update
goes wrong. Until the gate below passes, a btrfs install gets
Calamares' upstream subvolumes and **no snapshot promise** —
do not advertise snapshots for it anywhere user-facing.

## Where we actually are

- `config/includes.chroot/etc/calamares/modules/partition.conf`:
  erase default, ext4 default, `[ext4, btrfs, xfs]` offered,
  swap file default, automated LUKS pinned to LUKS1 (GRUB must
  unlock root; no separate /boot in the automated layout).
- No `mount.conf` override ships, so Calamares' upstream
  defaults decide btrfs subvolumes today — unverified against
  the trixie Calamares in the ISO. That unknown is the first
  thing to close (below), because overriding `mount.conf`
  means owning every upstream default in it (extraMounts for
  proc/sys/dev/run, EFI mounts, swapfile subvolume handling,
  mount options). A partial copy that drifts from upstream is
  an installer-breaker, which is why no config ships yet.

## Proposed layout (btrfs installs only)

| Mount | Subvolume | Why |
|---|---|---|
| `/` | `@` | snapper root config snapshots this |
| `/home` | `@home` | rollback never eats user files |
| `/var/log` | `@log` | logs survive rollback, stay out of snapshots |
| `/var/cache` | `@cache` | churn/size out of snapshots |
| `/.snapshots` | `@snapshots` | snapshots outside `@`, survives rollback of `@` |

Deliberately minimal (no @root/@srv/@opt zoo): every extra
subvolume is fstab surface and a place for Calamares, GRUB, or
snapper to disagree. Swap file: Calamares handles a dedicated
swap subvolume automatically (btrfs swapfiles need NOCOW);
verify in the matrix, do not hand-roll.

`mount.conf` proposal (doc only, do not ship as-is):

```yaml
btrfsSubvolumes:
    - mountPoint: /
      subvolume: /@
    - mountPoint: /home
      subvolume: /@home
    - mountPoint: /var/log
      subvolume: /@log
    - mountPoint: /var/cache
      subvolume: /@cache
    - mountPoint: /.snapshots
      subvolume: /@snapshots
```

Mount options to evaluate: `compress=zstd:1,noatime` (space
win on small disks; measure install/boot time in the matrix
before adopting).

## Snapper configuration (proposed)

- Packages: `snapper` (+ GUI only if a maintained one exists
  in trixie — verify names against the trixie index before
  adding anything; do not trust memory). Rollback boot-menu
  entries are the hard part: Debian has no grub-btrfs, so v1
  rollback is `snapper rollback` from the running system or a
  live USB, documented for the user — or a small custom GRUB
  script generating snapshot entries, which is its own gated
  piece of work. Do not promise boot-menu rollback in v1.
- Config dance: `snapper -c root create-config /` creates its
  own `/.snapshots` subvolume inside `@`. With `@snapshots`
  mounted at `/.snapshots` the known sequence is create-config,
  delete the subvolume it made, remount `@snapshots`, then
  `chmod 750 /.snapshots`. This must be scripted and proven in
  the installer context (chroot, `snapper --no-dbus`), never
  improvised on a user's machine.
- Retention: timeline snapshots OFF by default (disk churn);
  pre/post snapshots around APT transactions is the valuable
  trigger — design as a dpkg/apt hook calling
  `snapper create --type pre/post`, with number limits
  (e.g. keep 5) and a space floor. An update must never fail
  because snapshotting failed: hook errors are warnings.
- `/home` is not snapshotted in v1. Say so plainly in user
  docs: snapshots protect the system, not personal files.

## Decisions

Settled 2026-12-22: ext4 default, btrfs bonus (above). The cost
is accepted: fewer users get snapshot protection, in exchange
for not re-running every install test or betting first boot on
btrfs. Revisit only as its own decision with its own matrix.

Still open before building:

1. Rollback UX v1: live-USB/terminal only, or invest in GRUB
   snapshot entries?
2. Snapshot trigger: APT pre/post only, or also timeline?

## Gate + test matrix (all in VM, snapshot before each)

Prerequisite: extract the trixie Calamares `mount.conf` from
the ISO, diff against upstream, and base any override on that
exact file — byte-checked, like every other seed.

- [ ] ext4 erase install unchanged (regression).
- [ ] btrfs erase, no LUKS: subvolumes + fstab exactly as
      designed, boots, `snapper list` works, create + rollback
      a snapshot, `/home` file survives rollback, `/var/log`
      survives.
- [ ] btrfs + automated LUKS1: GRUB unlocks, boots, snapshot
      rollback still works.
- [ ] btrfs + swap file: swap active (`swapon --show`),
      suspend/resume still works.
- [ ] APT update creates pre/post pair; simulated failed
      snapshot (full disk) does not fail the update.
- [ ] Disk-full behaviour: snapshot cleanup keeps the system
      bootable; retention limits honoured.
- [ ] Dual-boot/manual partitioning untouched: existing
      partitions and other OS entries unchanged.
- [ ] xfs selectable still installs and boots (regression).

Only after the matrix passes: ship `mount.conf` override +
snapper packages + config in one change. The ext4 default does
not move in that change (settled above).
