# dhb-todo — Youness's To Do app, preinstalled in DHB-OS

Phase C (approved 2026-12-18): To Do ships in the ISO and sits in
the floating dock. This folder is the whole packaging; the dock /
Kickoff / core-list / CI wiring is listed at the bottom for whoever
integrates it (those files are shared with other Phase C work).

## Route chosen: build from pinned source, assemble .deb here

- **Not a release .deb.** v0.2.0 (2026-12-02, commit `8463660`) is
  34 commits behind main; v0.3.0 (2026-12-03, `9cf4416`) shipped
  Mac-only. Neither has the Dec 7 seven or the Dec 15 fifteen.
- **Not `cargo tauri build --bundles deb`.** Needs tauri-cli,
  `createUpdaterArtifacts: true` drags in updater signing (the
  malformed-secret blocker — irrelevant here, never needed), and
  the bundled desktop file is product-name based.
- **This:** `build.sh` clones `younesseddahby/ToDo-APP`, checks out
  the pin, disables the in-app updater in the build copy, runs
  plain `cargo build --release` (frontend embeds identically),
  and assembles `dhb-todo_<version>_amd64.deb` with dpkg-deb —
  same approach as `scripts/build-dhb-packages.sh`.

Pin: commit `fb998e6622642bc5f5b3740bd874bada5b87cb9f`
(main HEAD 2026-12-15, upstream version still `0.3.0`).
Package version: `0.3.0+git20251215.fb998e6-1` — honest about
being post-v0.3.0-tag code. Bump the pin + version together when
Youness says a newer To Do main is the one to ship; his per-item
pass/fail for the Dec 7/15 rounds is still pending, so this pin
is "current main", not "Youness-approved release".

## What the .deb contains

- `/usr/bin/todo-app` (stripped release binary)
- `/usr/share/applications/com.eddahby.todo.desktop`
  (`Name=To Do`, `Exec=todo-app`, `Icon=todo-app`,
  `Categories=Utility;Office;ProjectManagement;`). The file name
  matches the Tauri identifier `com.eddahby.todo`, so Wayland
  window-to-launcher matching and the dock pin just work.
  Upstream `packaging/todo-app.desktop` is NOT reused: its Exec
  points at `~/.local/bin/todo-app` (his Arch install).
- `/usr/share/icons/hicolor/scalable/apps/todo-app.svg`
  (upstream `packaging/todo-app.svg`, teal checkmark) plus
  48/128/256 PNGs generated at build time. `src-tauri/icons/*.png`
  do not exist in the upstream repo and `generate_context!()`
  panics without them, so build.sh rasterizes the SVG first
  (librsvg2-bin is a hard build dep).
- `/usr/share/doc/dhb-todo/{copyright,changelog.gz}` (MIT).

Offline rule intact: no backend added, tasks stay in
`~/.local/share/todo-app/tasks.json`. UI is English-only upstream
(French only in quick-add parsing) — EN/AR parity does not apply
to this app until upstream grows i18n. The updater check is
user-triggered in Settings, never automatic; it is disabled in
this build anyway so apt is the only update path.

## Dependencies (the honest cost)

Runtime `Depends` (trixie names, in `debian/control`):
`libwebkit2gtk-4.1-0`, `libjavascriptcoregtk-4.1-0`,
`libsoup-3.0-0`, `libgtk-3-0t64`, `libayatana-appindicator3-1`,
`librsvg2-2`, `libc6`, `libgcc-s1`, `libstdc++6`.

WebKitGTK is new to the image (Firefox ESR does not use it) and
it is not small: `libwebkit2gtk-4.1-0` alone is ~24 MB download /
~97 MB installed in trixie, and it pulls bubblewrap,
xdg-dbus-proxy, gstreamer1.0-plugins-base/-good, libenchant-2-2,
libsecret-1-0, libharfbuzz-icu0 and friends. Expect roughly
25–35 MB extra ISO download and 120–160 MB installed for the
whole stack (measure on the first CI ISO `.packages` diff; do
not quote these as exact). That is the price of a Tauri app in a
light distro — Youness approved the app in the dock knowing it
is his own; if size ever matters more, this is the first lever.

Build deps (CI container): `git python3 pkg-config
build-essential libwebkit2gtk-4.1-dev
libjavascriptcoregtk-4.1-dev libsoup-3.0-dev libgtk-3-dev
libayatana-appindicator3-dev librsvg2-dev libssl-dev libxdo-dev
file librsvg2-bin` + current stable Rust via rustup (trixie's
rustc 1.85 predates the locked Tauri 2.13 tree). First build
compiles ~540 locked crates: budget 10–20 min on a GitHub
runner, cache `~/.cargo/registry` + the target dir keyed on the
pin. `--locked` cannot be used: the pinned Cargo.lock still
records todo-app 0.2.0 vs Cargo.toml 0.3.0; build.sh asserts
cargo changes only that one line.

## Integration edits (parent applies; not done in this folder)

1. **CI workflow** (`.github/workflows/build-iso.yml`, needs
   Youness's workflow edit): before `sh build.sh`, build the
   .deb and drop it where live-build installs local packages:

   ```yaml
       - name: Cache dhb-todo cargo build
         uses: actions/cache@v4
         with:
           path: |
             ~/.cargo/registry
             ~/.cargo/git
             dhb-todo-work
           key: dhb-todo-${{ hashFiles('packaging/dhb-todo/build.sh') }}
           restore-keys: |
             dhb-todo-

       - name: Build dhb-todo .deb
         run: |
           apt-get install -y --no-install-recommends \
             git pkg-config build-essential file librsvg2-bin \
             libwebkit2gtk-4.1-dev libjavascriptcoregtk-4.1-dev \
             libsoup-3.0-dev libgtk-3-dev \
             libayatana-appindicator3-dev librsvg2-dev \
             libssl-dev libxdo-dev curl ca-certificates
           curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
             | sh -s -- -y --profile minimal --default-toolchain stable
           export PATH="$HOME/.cargo/bin:$PATH"
           DHB_TODO_WORK="$PWD/dhb-todo-work" \
             sh packaging/dhb-todo/build.sh dist
           mkdir -p config/packages.chroot
           cp dist/dhb-todo_*_amd64.deb config/packages.chroot/
   ```

   `config/packages.chroot/` is live-build's local-package dir:
   the .deb is installed into the squashfs and its Depends are
   resolved from the Debian archive (recommends still off).
   Calamares unpackfs carries it into the installed system; it
   must NOT be added to the Calamares removal list. The .deb is
   a CI artifact, never committed (snapshot pushes are text).

2. **Core list** (`config/package-lists/dhb-core.list.chroot`):
   do NOT add `dhb-todo` (not in the Debian archive; apt would
   fail — it arrives via packages.chroot). Add the runtime stack
   explicitly so the audit sees what ships, per PACKAGE-POLICY:

   ```
   # To Do (dhb-todo, packaging/dhb-todo): Tauri/WebKitGTK runtime.
   # The dhb-todo .deb itself is built in CI into
   # config/packages.chroot, not named here (not in Debian).
   libwebkit2gtk-4.1-0
   libjavascriptcoregtk-4.1-0
   libsoup-3.0-0
   libgtk-3-0t64
   libayatana-appindicator3-1
   librsvg2-2
   ```

3. **Dock** (both seed copies, byte-identical — skel + /etc/xdg
   `plasma-org.kde.plasma.desktop-appletsrc`), in
   `[Containments][3][Applets][11][Configuration][General]`
   append to `launchers=`:
   `,applications:com.eddahby.todo.desktop`
   (after Discover, or before it if Youness wants his app more
   prominent — his call, default here is append).

4. **Kickoff favourites** (same two seed files, both Kickoff
   applets `[Containments][2][Applets][4]` and
   `[Containments][3][Applets][9]`): append
   `,applications:com.eddahby.todo.desktop` to `favorites=`.

5. **check.sh assertion suggestion:**

   ```sh
   # dhb-todo: packaging present, pin documented, dock/favourites
   # point at the desktop file the .deb ships.
   for f in packaging/dhb-todo/build.sh \
       packaging/dhb-todo/com.eddahby.todo.desktop \
       packaging/dhb-todo/todo-app.svg \
       packaging/dhb-todo/debian/control; do
       [ -f "$f" ] || fail "missing file: $f"
   done
   sh -n packaging/dhb-todo/build.sh
   grep -qx 'Name=To Do' packaging/dhb-todo/com.eddahby.todo.desktop \
       || fail "dhb-todo desktop Name is not 'To Do'"
   grep -q 'applications:com.eddahby.todo.desktop' \
       config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
       || fail "To Do not in dock/favourites seed"
   grep -qx 'libwebkit2gtk-4.1-0' \
       config/package-lists/dhb-core.list.chroot \
       || fail "WebKitGTK runtime missing from core list"
   if grep -qx 'dhb-todo' config/package-lists/dhb-core.list.chroot; then
       fail "dhb-todo must not be in core list (CI packages.chroot)"
   fi
   ```

6. **Welcome bundles:** no change. To Do is preinstalled, not a
   bundle; do not offer it in bundles.json.

## Status

Packaging written and verified 2026-12-18 in the build sandbox
(Ubuntu 24.04 + rustc 1.100, WebKitGTK 4.1 dev present — the ISO
.deb itself must be rebuilt in the trixie CI container, glibc
differs): `build.sh` end-to-end PASS, .deb 5.0 MB, stripped
binary 17.6 MB, Installed-Size 17200 KiB, fake-root extract with
executable binary + desktop entry + icons verified by the
script. First cold compile of the locked tree took ~13 min at
3 jobs on a throttled sandbox CPU; cached rerun 15 s. Two traps
found and handled in build.sh: `generate_context!()` panics
without `src-tauri/icons/32x32.png` (generated from the SVG,
hence the librsvg2-bin build dep), and `--locked` refuses the
stale lockfile version line. Local icon rasterization used a
PIL shim (no librsvg2-bin in the sandbox); the CI rsvg-convert
path is standard but not yet exercised.

Still owed before it is real: CI step above (Youness's workflow
edit), first ISO build with the .deb in packages.chroot, VM
proof that the dock icon launches To Do and tasks persist in
the installed system, and the `.packages` size diff for the
WebKit stack.
