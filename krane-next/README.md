# Krane Next

A native **C++20 / Qt 6 / QML** desktop shell built for **Arch Linux ARM** running **LXQt 2 + Openbox (X11)**, modeled after the clean, productivity-first **Remix OS for PC** desktop experience.

## Features

- **Bottom Taskbar (`48px`)**: EWMH dock struts (`_NET_WM_STRUT_PARTIAL`) so maximized Openbox windows never overlap it, Start button, running window list with active indicator and minimize/focus toggle, workspace switcher, StatusNotifierItem system tray, status cluster, clock, and notification bell.
- **Start Drawer & Command Palette**: Floating bottom-left app drawer indexed from XDG `.desktop` files with live search, pinned apps, categories, and inline power controls (`logind`). Centered Command Palette supports fuzzy app launch, quick math (`= 16 * 9`), and system actions (`wifi`, `bluetooth`, `mute`, `widgets`, `wallpaper`).
- **Control Center**: Floating bottom-right quick settings card for Wi-Fi (NetworkManager), Bluetooth (BlueZ), PipeWire volume & microphone sliders, screen brightness (`logind` / `/sys/class/backlight`), and MPRIS media playback.
- **Notification Center & OSD**: Full `org.freedesktop.Notifications` D-Bus server with floating toast cards, a right-edge slide-in Remix-style Notification & Action Center sidebar, Do Not Disturb mode, and auto-dismissing volume/brightness OSD pills.
- **Desktop Layer & Widgets**: Full-bleed wallpaper surface (`_NET_WM_WINDOW_TYPE_DESKTOP`) with right-click context menu, slideshow timer, and draggable snap-to-grid Clock, System Monitor (`/proc` CPU/RAM/thermal), and Media widgets persisted to `~/.config/krane-next/config.json`.
- **Single-Process Architecture**: One lightweight C++ daemon drives every QML window, sharing icons, D-Bus connections, and caches for low RAM usage on ARM boards.

## Arch Linux ARM Dependencies

```bash
sudo pacman -S --needed \
    cmake ninja gcc pkgconf \
    qt6-base qt6-declarative qt6-svg \
    libxcb xcb-util-wm libx11 \
    pipewire wireplumber \
    networkmanager bluez upower \
    openbox lxqt-session pcmanfm-qt \
    noto-fonts hicolor-icon-theme
```

Optional packages:
- `picom` — lightweight X11 compositor for translucent surfaces and shadows
- `libdbusmenu-lxqt` — richer native DBusMenu context menus for tray icons
- `papirus-icon-theme` — crisp desktop icons

## Build & Install

### Using CMake + Ninja

```bash
cd krane-next
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
sudo cmake --install build
```

### Using `makepkg` (Arch package)

```bash
cd krane-next
makepkg -si
```

## LXQt + Openbox Session Setup

1. Disable conflicting stock LXQt autostart modules (`lxqt-panel`, `lxqt-notificationd`, and desktop icon handling in `lxqt-config-session`), or run:
   ```bash
   /usr/share/krane-next/krane-next-autostart.sh
   ```
2. Add the keybindings from `config/openbox-rc-snippet.xml` to `~/.config/openbox/rc.xml` and run `openbox --reconfigure`.
3. Optionally test inside a nested X11 display before replacing your main session:
   ```bash
   Xephyr :2 -screen 1280x720 -ac &
   DISPLAY=:2 openbox &
   DISPLAY=:2 ./build/krane-next
   ```

## IPC Commands

```bash
krane-next --toggle-launcher
krane-next --toggle-palette
krane-next --toggle-control-center
krane-next --toggle-notifications
krane-next --volume-up | --volume-down | --volume-mute
krane-next --brightness-up | --brightness-down
krane-next --reload-config
```

## Configuration

Settings persist atomically to `~/.config/krane-next/config.json`:
- Pinned desktop IDs
- Taskbar height and window labels toggle
- Wallpaper path, fit mode, and slideshow directory/interval
- Desktop widget visibility and normalized `(x, y)` coordinates
- Do Not Disturb mode, 24-hour clock format, and accent color
