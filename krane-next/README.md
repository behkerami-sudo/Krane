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

### CMake + Ninja
```bash
cd krane-next
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DKRANE_BUILD_TESTS=ON
cmake --build build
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
3. **Optional Openbox keybindings & theme**: Merge entries from `/usr/share/krane-next/openbox-rc-snippet.xml` into `~/.config/openbox/rc.xml` (and set `<theme><name>KraneNext</name></theme>` to enable the flat Material geometric window title bar theme installed at `/usr/share/themes/KraneNext/openbox-3/themerc`), then run `openbox --reconfigure`.
4. **Optional backlight fallback**: If `systemd-logind` brightness control is denied, add your user to the `video` group (`sudo usermod -aG video "$USER"`) and reboot/re-login. The installed udev rule `/usr/lib/udev/rules.d/90-krane-backlight.rules` handles group permissions.
5. **Uninstall safely**:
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
- **Appearance**: `colorMode` (`"dark"` [default] / `"light"` unified semantic theme system), `fontFamily` (`"Noto Sans"`), `fontSize` (`10–20`, default `15`), `fontScale` (`0.8–1.5`, default `1.0`), `iconTheme` (`""` = auto-detect, prioritizes `Papirus-Dark`/`Papirus`/`Papirus-Light` when installed), `accentColor`, `use24HourClock`, `doNotDisturb`
- **Bottom Panel / Dock**: `panelVisibility` (`"always"` / `"auto"` / `"intelligent"` / `"never"`), `panelHeight` (`36–84`, default `64`), `panelWidthPercent` (`40–100`, default `100`), `panelFloating` (`false`), `panelHorizontalMargin` (`0–48`, default `16`), `panelBottomMargin` (`0–48`, default `10`), `panelCornerRadius` (`0–32`, default `20`), `panelShowRunningApps` (`true`), `panelShowPinnedApps` (`true`), `panelIconAlignment` (`"left"` / `"center"`), `panelShowActiveIndicator` (`true`), `showWindowLabels` (`true`), `pinnedApps`
- **Tablet Sizing System** (10.1" FHD `1920×1200` / `1200×1920`, iPadOS-referenced): unified typography ramp (`12`/`14`/`15`/`18`/`24`/`50` px), balanced icon scale (`18`/`22`/`26`/`30` px), `44–48` logical px touch targets, `60` px toolbars, uniform `284×152` `WidgetCard` desktop widgets (`20` px radius, `16` px padding & gutter), and orientation-aware overlay clamping
- **Motion & Animations** (MT8183 60 FPS GPU-friendly opacity/transform motion): `animationsEnabled` (`true`), `animationIntensity` (`"subtle"` / `"balanced"` [default] / `"expressive"`), `animationSpeed` (`0.5–2.0`, default `1.0`), `reduceMotion` (`false`)
- **Display & Tablet**: `touchMode`, `autoRotate`, `rotation`, `keyboardCommand`
- **Weather Widget** (Open-Meteo + offline cache at `~/.cache/krane-next/weather-cache.json`): `weatherCity`, `weatherCountry`, `weatherLatitude`, `weatherLongitude`, `weatherUnit` (`"C"` default / `"F"`), `weatherRefreshMinutes` (`10–180`, default `30`), `weatherShowHighLow` (`true`)
- **Wallpaper & Widgets**: `wallpaperPath`, `wallpaperFit` (`crop`/`fit`/`stretch`), `wallpaperDir`, `slideshowSeconds`, `showWidgets`, `widgets` (symmetrical 2-column grid with `clock`, `weather`, `calendar`, `sysmon`, `media` enabled flags, normalized coordinates, optional `w`/`h` size, `16` px grid snapping, and one-tap **Reset Grid**)

## Known Limitations

- **Native Qt 6 build verification**: The audit container lacked Qt 6, CMake, Ninja, and XCB headers, so native ARM64/x86_64 Qt 6 compilation, `qmllint`, D-Bus integration, and on-device MT8183 testing must be performed on Arch Linux ARM.
- **NetworkManager saved-profile lookup**: `NetworkService::findSavedConnectionPath()` uses synchronous D-Bus calls only on the rare user-triggered path of reconnecting to a saved network with an empty password.
- **Wayland**: This release targets X11 (`Openbox`). `WindowBackend` abstracts window operations for a future Wayland backend.
- **Screen locking**: `PowerService::lockScreen()` invokes `loginctl lock-session`, falling back to `xdg-screensaver lock` or `i3lock`; you need a running locker (or `i3lock`) in standalone Openbox.
- **DBusMenu depth**: `TrayService` currently renders top-level `com.canonical.dbusmenu` items (nested submenus are not expanded yet).
