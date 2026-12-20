# Krane Next

A lightweight, touch-first **C++20 / Qt 6 / QML** desktop shell built for **Arch Linux ARM (`aarch64`)** targeting the **Lenovo Chromebook Duet (Google Krane / MediaTek MT8183 / Mali-G72 / 4 GB RAM / 1200×1920)** running **Openbox + LXQt 2 (X11)** — with a Remix OS 2 + KDE Next-inspired interface.

> **Plasma 6 safety**: Krane Next is completely independent of KDE Plasma 6 and installs an isolated `Krane Next (Openbox)` XSession entry (`/usr/share/xsessions/krane-next.desktop`). Your existing Plasma 6 configuration and session remain untouched.

## Architecture

- Single-process C++20 daemon (`krane-next`) serving all QML windows over `QtQuick` (`QSG_RENDER_LOOP=basic` default on ARM X11).
- Abstract `WindowBackend` interface (`src/core/WindowBackend.h`) decouples QML and services from `X11WindowManager` (EWMH/XCB), allowing a future Wayland backend (`wlr-layer-shell` / `ext-workspace`) without rewriting the shell.
- Event-driven Linux integrations: NetworkManager D-Bus, BlueZ D-Bus, WirePlumber/PipeWire (`wpctl` with `pactl` fallback), UPower + `/sys/class/power_supply` fallback, `systemd-logind` + `/sys/class/backlight` fallback, `org.freedesktop.Notifications` 1.2, `org.kde.StatusNotifierWatcher` + `com.canonical.dbusmenu`, MPRIS2, `xrandr` + `xinput` + `iio-sensor-proxy` rotation, and `onboard` / fallback virtual keyboard integration.

## Exact Arch Linux ARM Dependencies

### Required runtime + build packages
```bash
sudo pacman -S --needed \
    cmake ninja gcc pkgconf \
    qt6-base qt6-declarative qt6-svg \
    libxcb xcb-util-wm libx11 \
    pipewire wireplumber \
    networkmanager bluez upower \
    xorg-xrandr xorg-xinput polkit \
    noto-fonts hicolor-icon-theme
```

### Recommended optional packages
```bash
sudo pacman -S --needed \
    openbox lxqt-session lxqt-policykit \
    pcmanfm-qt qterminal picom \
    onboard iio-sensor-proxy \
    papirus-icon-theme xdg-utils i3lock qt6-tools
```

## Build & Install

### CMake + Ninja (use `-j1` on 4 GB RAM ARM64 Duet)
```bash
# Optional backup of existing Krane Next & Openbox user configs
mkdir -p ~/krane-backup-$(date +%Y%m%d)
cp -a ~/.config/krane-next ~/.config/openbox ~/krane-backup-$(date +%Y%m%d)/ 2>/dev/null || true

cd krane-next
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DKRANE_BUILD_TESTS=ON
cmake --build build -j1
ctest --test-dir build --output-on-failure
sudo cmake --install build
```

### Arch Linux Package (`makepkg`)
```bash
cd krane-next
makepkg -si
```

### Optional `qmllint` validation (on Arch Linux ARM)
```bash
/usr/lib/qt6/bin/qmllint qml/Main.qml qml/*/*.qml
```

## Migration-Safe Installation & Testing

1. **Test first in a nested X11 window (zero impact on Plasma 6)**:
   ```bash
   Xephyr :2 -screen 1200x1920 -ac &
   DISPLAY=:2 openbox &
   DISPLAY=:2 /usr/bin/krane-next
   ```
   (Or `1920x1200` for landscape testing.)
2. **Use the standalone session**: Log out of Plasma 6 and pick **`Krane Next (Openbox)`** from SDDM or LightDM. Plasma 6 stays installed and untouched.
3. **Unify external LXQt / Openbox window decorations (backup-first)**:
   ```bash
   /usr/share/krane-next/apply-krane-theme.sh
   ```
   This backs up `~/.config/openbox/rc.xml` with a timestamp, activates the flat Material geometric **`KraneNext`** Openbox 3 theme (`NLIMC` title layout, `Noto Sans`), and copies `krane-next-qt.qss` into `~/.config/krane-next/` without touching KDE Plasma 6.
4. **Optional Openbox keybindings**: Merge entries from `/usr/share/krane-next/openbox-rc-snippet.xml` into `~/.config/openbox/rc.xml`, then run `openbox --reconfigure`.
5. **Optional backlight fallback**: If `systemd-logind` brightness control is denied, add your user to the `video` group (`sudo usermod -aG video "$USER"`) and reboot/re-login. The installed udev rule `/usr/lib/udev/rules.d/90-krane-backlight.rules` handles group permissions.
6. **Uninstall safely**:
   - If installed via `makepkg`: `sudo pacman -R krane-next`
   - If installed via `cmake --install`: `sudo xargs rm -f < build/install_manifest.txt`
   - Optionally remove user config: `rm -rf ~/.config/krane-next`

## IPC Commands

```bash
krane-next --toggle-launcher
krane-next --toggle-palette
krane-next --toggle-control-center
krane-next --toggle-notifications
krane-next --toggle-settings
krane-next --toggle-files
krane-next --volume-up | --volume-down | --volume-mute
krane-next --brightness-up | --brightness-down
krane-next --rotate-next | --rotate-normal | --rotate-right | --rotate-inverted | --rotate-left
krane-next --toggle-auto-rotate
krane-next --toggle-keyboard
krane-next --lock-screen
krane-next --reload-config
```

## Configuration

Stored atomically in `~/.config/krane-next/config.json` (template at `/usr/share/krane-next/default-config.json`) and editable live via **Krane Settings** (`W-i`, Control Center gear button, Start Drawer footer, Desktop menu, or Command Palette):
- **Appearance & Unified OS Theme**: `colorMode` (`"light"` / `"dark"` unified semantic theme system), `fontFamily` (`"Noto Sans"`), `fontSize` (`10–20`, default `15`), `fontScale` (`0.8–1.5`, default `1.0`), `iconTheme` (`""` = auto-detect, prioritizes `Papirus-Dark`/`Papirus`/`Papirus-Light` when installed), `accentColor`, `use24HourClock`, `doNotDisturb`. Sync matching **Openbox** (`KraneNext` / `KraneNext-Dark` with custom geometric 16×16 XBM button bitmaps), **LXQt** (`lxqt/themes/KraneNext`), and **Qt Widgets** (`krane-next-qt.qss` / `krane-next-qt-dark.qss`) themes via **Krane Settings → Appearance / Windows & Themes** or:
  ```bash
  /usr/share/krane-next/apply-krane-theme.sh --mode light   # or --mode dark
  /usr/share/krane-next/apply-krane-theme.sh --rollback     # restore latest backup
  ```
  All modified user config files are backed up with timestamps under `~/.config/krane-next/backups/` and KDE Plasma 6 configs are never touched.
- **Bottom Panel / Floating Dock**: `panelVisibility` (`"always"` / `"auto"` / `"intelligent"` / `"never"`), `panelHeight` (`36–84`, default `66`), `panelWidthPercent` (`40–100`, default `94`), `panelFloating` (`true`), `panelHorizontalMargin` (`0–48`, default `18`), `panelBottomMargin` (`0–48`, default `10`), `panelCornerRadius` (`0–32`, default `22`), `panelShowRunningApps` (`true`), `panelShowPinnedApps` (`true`), `panelIconAlignment` (`"center"` / `"left"`, default `"center"`), `panelShowActiveIndicator` (`true`), `showWindowLabels` (`true`), `pinnedApps`
- **Krane Settings (Redesigned)**: Grouped navigation sidebar (`Personalization`, `Desktop & Windows`, `System`), instant cross-section **Search Settings** filter, layered flat card hierarchy, smooth fade/slide page transitions (`Theme.animPage`), and one-tap external app theme sync.
- **Tablet Sizing System** (10.1" FHD `1920×1200` / `1200×1920`): unified typography ramp, balanced icon scale, `44–48` logical px touch targets, flat zero-shadow Material geometric bento tiles (`small` 156×156, `medium` 328×156, `tall` 156×328, `large` 328×328, custom drag resize `148..640` × `140..480`), and orientation-aware overlay clamping
- **Native File Manager (`--toggle-files`)**: Lightweight Qt 6/QML browser (`FilesWindow.qml` + `FileManagerService`) with locations + storage usage bars, clickable breadcrumbs, search filter, grid/list toggle, scaled async image thumbnails, inline create/rename/delete/copy/cut/paste, and one-tap **Open in PCManFM-Qt** fallback
- **Motion & Diagnostics** (MT8183 GPU/RAM friendly): `animationsEnabled` (`true`), `ambientAnimations` (`"smart"` / `"continuous"` / `"off"`), `animationIntensity` (`"subtle"` / `"balanced"` / `"expressive"`), `animationSpeed` (`0.5–2.0`, default `1.0`), `reduceMotion` (`false`), plus live RSS memory, CPU%, render loop, compositor status, and FPS readout in **Settings → Performance**
- **Display & Tablet**: `touchMode`, `autoRotate`, `rotation`, `keyboardCommand`
- **Weather Widget** (Open-Meteo + offline cache at `~/.cache/krane-next/weather-cache.json`): `weatherCity`, `weatherCountry`, `weatherLatitude`, `weatherLongitude`, `weatherUnit` (`"C"` default / `"F"`), `weatherRefreshMinutes` (`10–180`, default `30`), `weatherShowHighLow` (`true`)
- **Wallpaper & Widgets**: `wallpaperPath`, `wallpaperFit` (`crop`/`fit`/`stretch`), `wallpaperDir`, `slideshowSeconds`, `showWidgets`, `widgets` (deduplicated single-source-of-truth bento grid synced live between Desktop and Settings via `configService.widgetList`)

## Built-in GitHub Updater & Recovery

Open **Krane Settings → System Update** to update directly from [`https://github.com/behkerami-sudo/Krane`](https://github.com/behkerami-sudo/Krane) without a terminal:

1. **Check**: `GitHubClient` prefers the latest stable GitHub Release and falls back to the latest `main` branch commit when no releases exist.
2. **Download & Validate**: Streams the official GitHub tarball to `~/.cache/krane-next/updater/`, verifies domain/redirect allowlists, SHA-256 checksum, tar entry paths (Zip Slip protection), `CMakeLists.txt` project identity, build tools, and free disk space (≥ 600 MB).
3. **Build (`-j1`)**: Runs unprivileged `cmake --build -j1` (single-job low-RAM mode for MT8183 ~4 GB RAM), verifies the built ELF binary, runs `ctest`, and runs `qmllint` if installed. The live desktop stays running during compilation.
4. **Install & Automatic Rollback**: After explicit confirmation in the UI, `UpdateInstaller` invokes `/usr/lib/krane-next/krane-update-helper` via Polkit (`org.krane.next.update`). The helper backs up the previous binary and system assets to `/var/lib/krane-next/backup/previous/`, installs via `cmake --install`, verifies `/usr/bin/krane-next --version`, and automatically restores the backup if install or verification fails. User configs and widgets in `~/.config/krane-next/` are never overwritten.
5. **Manual Recovery (if ever needed)**:
   ```bash
   sudo /usr/lib/krane-next/krane-update-helper rollback
   ```
   Or tap **Rollback Previous** inside **Krane Settings → System Update**.

## Known Limitations

- **Native Qt 6 build verification**: The audit container lacked Qt 6, CMake, Ninja, and XCB headers, so native ARM64/x86_64 Qt 6 compilation, `qmllint`, D-Bus integration, and on-device MT8183 testing must be performed on Arch Linux ARM.
- **NetworkManager saved-profile lookup**: `NetworkService::findSavedConnectionPath()` uses synchronous D-Bus calls only on the rare user-triggered path of reconnecting to a saved network with an empty password.
- **Wayland**: This release targets X11 (`Openbox`). `WindowBackend` abstracts window operations for a future Wayland backend.
- **Screen locking**: `PowerService::lockScreen()` invokes `loginctl lock-session`, falling back to `xdg-screensaver lock` or `i3lock`; you need a running locker (or `i3lock`) in standalone Openbox.
- **DBusMenu depth**: `TrayService` currently renders top-level `com.canonical.dbusmenu` items (nested submenus are not expanded yet).
