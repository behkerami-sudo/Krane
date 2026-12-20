import { useState } from "react";
import {
  CheckCircle2,
  AlertTriangle,
  Terminal,
  Copy,
  Check,
  ShieldCheck,
  Cpu,
  Layers,
  Package,
  TestTube2,
  Wrench,
  BookOpen,
  Monitor,
} from "lucide-react";
import landscapeSnapshot from "./assets/images/krane_landscape_snapshot_1797684047647.jpg";
import portraitSnapshot from "./assets/images/krane_portrait_snapshot_1797684047700.jpg";
import weatherSettingsSnapshot from "./assets/images/krane_settings_weather_1797716659961.jpg";
import unifiedDarkSnapshot from "./assets/images/krane_unified_dark_1797718411253.jpg";
import unifiedLightSnapshot from "./assets/images/krane_unified_light_1797718415243.jpg";
import programsLightSnapshot from "./assets/images/krane_programs_light_1797719680636.jpg";
import programsDarkSnapshot from "./assets/images/krane_programs_dark_1797719680985.jpg";
import programsFlatLightSnapshot from "./assets/images/krane_programs_flat_light_1797720069084.jpg";
import programsFlatDarkSnapshot from "./assets/images/krane_programs_flat_dark_1797720070094.jpg";
import bentoDesktopSnapshot from "./assets/images/krane_bento_desktop_v2_1797757843598.jpg";
import filesWindowSnapshot from "./assets/images/krane_files_window_v2_1797757845096.jpg";
import settingsPerfSnapshot from "./assets/images/krane_settings_perf_1797757825463.jpg";

type SectionId = "snapshot" | "fixes" | "tests" | "build" | "install" | "limits";

interface FixGroup {
  category: string;
  items: { target: string; summary: string }[];
}

const FIX_GROUPS: FixGroup[] = [
  {
    category: "Core Architecture & X11 Backend",
    items: [
      {
        target: "src/core/WindowBackend.h",
        summary:
          "Extracted abstract WindowBackend interface so a future Wayland backend (wlr-layer-shell / ext-workspace) can slot in without modifying QML or services.",
      },
      {
        target: "src/core/CoreUtils.h",
        summary:
          "Added pure C++20 utilities (recursion-guarded MathEvaluator, single-pass Exec field-code stripper, notification HTML/entity sanitizer, validators, touch rotation matrices, underflow-safe CPU delta helper).",
      },
      {
        target: "src/core/X11WindowManager.{h,cpp}",
        summary:
          "Added missing <cstdlib> and <QList>, preserved existing XCB event masks, bounded _NET_DESKTOP_NAMES reads with strnlen(), fixed empty WM_CLASS fallback, fixed minimized check in activateOrMinimize(), corrected multi-monitor strut offsets, and debounced PROPERTY_NOTIFY refreshes.",
      },
      {
        target: "src/core/ConfigService.{h,cpp}",
        summary:
          "Added missing <QFileInfo>, destructor flush for pending debounced saves, atomic write error reporting (lastError), validation of hex colors/fit/rotation/wallpaper existence, and touch/rotation/keyboard config keys.",
      },
      {
        target: "src/core/IpcService.{h,cpp}",
        summary:
          "Added single-instance guard (isServerRunning), UserAccessOption socket permissions, 4 KiB payload cap, buffered line parsing, and safe lambda lifetimes.",
      },
      {
        target: "src/core/AppIndexService.{h,cpp}",
        summary:
          "Recursive .desktop indexing (including Flatpak dirs), QFileSystemWatcher auto-rescan, TryExec/OnlyShowIn/NotShowIn filtering, localized Name/Comment, real clipboard copy, terminal fallback chain, and rotation/keyboard/lock palette actions.",
      },
      {
        target: "src/core/SysStatsService.{h,cpp}",
        summary:
          "Pauses /proc polling when monitor widget is hidden (setActive), prioritizes MT8183 SoC/CPU thermal zones over battery sensors, caches QRegularExpression objects, and guards CPU delta underflows.",
      },
      {
        target: "src/core/IconProvider.{h,cpp}",
        summary:
          "Added thread-safe bounded pixmap cache (64 entries) to render SNI tray IconPixmap images via sni: URLs.",
      },
    ],
  },
  {
    category: "System Services & Hardware Controls",
    items: [
      {
        target: "src/services/NetworkService.{h,cpp}",
        summary:
          "Fixed disconnectWifi() to use D-Bus Device.Disconnect instead of disabling the Wi-Fi radio; eliminated plaintext Wi-Fi passwords in /proc/<pid>/cmdline via D-Bus AddAndActivateConnection; added event-driven NM signals (30 s fallback poll).",
      },
      {
        target: "src/services/BluetoothService.{h,cpp}",
        summary:
          "Async GetManagedObjects parsing, removed unused BluezManagedObjects metatype registration, added BlueZ D-Bus signal subscriptions, and implemented pairAndConnect() (Pair -> Trusted=true -> Connect) with inline error reporting.",
      },
      {
        target: "src/services/AudioService.{h,cpp}",
        summary:
          "Removed unused pw_init/pw_deinit overhead and blocking waitForFinished(600) calls; moved wpctl/pactl calls to async QProcess with 10 s background polling and error reporting.",
      },
      {
        target: "src/services/BrightnessService.{h,cpp}",
        summary:
          "Prefers MT8183 backlight sysfs paths with actual_brightness fallback, enforces safe 2% floor, reports lastError, and refreshes slider state on write failure.",
      },
      {
        target: "src/services/PowerService.{h,cpp}",
        summary:
          "Added UPower PropertiesChanged subscription, /sys/class/power_supply fallback, time-to-empty/full strings, 15%/5% low-battery warnings, canSuspend check, and lockScreen() (loginctl -> xdg-screensaver -> i3lock).",
      },
      {
        target: "src/services/NotificationService.{h,cpp}",
        summary:
          "Sanitizes markup for Text.PlainText, handles Spec 1.2 expireTimeout==0 sticky notifications, supports image-path fallback, guards ID wrap past 0, aligns version to 0.2.0, and surfaces D-Bus ownership conflicts.",
      },
      {
        target: "src/services/TrayService.{h,cpp}",
        summary:
          "Fixed missing addWatchedService/removeWatchedService, subscribed to SNI signals, decoded ARGB32 IconPixmap payloads, implemented pure-Qt com.canonical.dbusmenu GetLayout + Event(\"clicked\"), and added explicit <utility> include.",
      },
      {
        target: "src/services/MprisService.{h,cpp}",
        summary:
          "Replaced 3 s polling with NameOwnerChanged and PropertiesChanged D-Bus signals and safe QDBusArgument metadata extraction.",
      },
      {
        target: "src/services/DisplayService.{h,cpp} (new)",
        summary:
          "Async xrandr output rotation, xinput touchscreen Coordinate Transformation Matrix sync (Goodix/ELAN touch/stylus, excluding touchpad), and optional iio-sensor-proxy accelerometer auto-rotation.",
      },
      {
        target: "src/services/KeyboardService.{h,cpp} (new)",
        summary:
          "On-screen keyboard toggle preferring onboard D-Bus interface with fallbacks to matchbox-keyboard, florence, maliit-keyboard, kvkbd, or custom command.",
      },
    ],
  },
  {
    category: "QML Touch Interfaces & Visual Polish",
    items: [
      {
        target: "qml/windows/*.qml",
        summary:
          "Replaced Qt.Popup with Qt.Tool + onActiveChanged dismissal to prevent X11 touch grab freezes; added swipe-up Start Drawer, swipe-down dismiss, swipe-right toast/sidebar dismiss, and press-and-hold pin/desktop menus.",
      },
      {
        target: "StartDrawer.qml & ToastOverlay.qml",
        summary:
          "Fixed MouseArea z-order occlusion on pin badge and toast click handlers; added scrollable pinned strip, Lock button, and inline notification action buttons.",
      },
      {
        target: "BottomPanel.qml & Main.qml",
        summary:
          "Bounded horizontal ListView window strip to avoid collisions at 1200 px portrait width, clamped popup geometry for 1200x1920 / 1920x1200 rotation, aligned clocks to minute boundaries, and added OSK toggle + DBusMenu popup.",
      },
      {
        target: "ControlCenter.qml & Theme.qml",
        summary:
          "Scrollable Flickable layout, 2x3 quick toggle grid (+Rotate/+Keyboard), Wi-Fi Disconnect + password visibility toggle, Bluetooth Pair/Connect/Disconnect, inline error banners, dynamic accent tokens, and Theme.animationsEnabled gating across SystemMonitorWidget.",
      },
    ],
  },
  {
    category: "Krane Settings, Bottom Panel & Motion Design",
    items: [
      {
        target: "qml/windows/SettingsWindow.qml (new)",
        summary:
          "Responsive tablet-friendly settings window (sidebar >= 640 px, compact tabs < 640 px) reusing ConfigService with 4 pages: Appearance (font family, size 10-20 px, scale 0.8-1.5, auto-detected icon themes surfacing Papirus/Papirus-Dark/Papirus-Light, live preview), Bottom Panel, Animations, and Display & Tablet.",
      },
      {
        target: "qml/components/{SettingSwitch,SettingDropdown,SegmentedControl}.qml (new)",
        summary:
          "Reusable touch-friendly controls following Krane Next's visual language with zero heavyweight dependencies.",
      },
      {
        target: "BottomPanel.qml, Main.qml & X11WindowManager",
        summary:
          "Unified dock supporting Always Show, Auto Hide, Intelligent Hide (tracks real openAppWindowCount, filtering out TOOLBAR/COMBO/DND), and Never Show; floating or full-width geometry (height 36-80 px, width 40-100%, margins 0-48 px, corner radius 0-32 px), pinned/running toggles, left/center icon alignment, active indicator toggle, and 6 px edge reveal strip.",
      },
      {
        target: "Theme.qml, IconProvider & UI Overlays",
        summary:
          "iPadOS-inspired GPU-friendly opacity/transform motion (120-250 ms, Balanced default for MT8183, Subtle/Balanced/Expressive intensity, 0.5-2.0x speed, Reduce Motion & Animations Off overrides) applied across Start Drawer, Control Center, Command Palette, Notification Sidebar, ToastOverlay, OSD, and Dock; live icon reloads via ?rev= cache-busting and QGuiApplication::setFont().",
      },
      {
        target: "main.cpp, openbox-rc-snippet.xml & CMakeLists.txt",
        summary:
          "Added --toggle-settings IPC (W-i Openbox binding), Settings entry points (Control Center gear, Start Drawer footer, Desktop menu, Command Palette), live font/icon theme sync, and registered all 4 new QML files in CMakeLists.txt.",
      },
    ],
  },
  {
    category: "Dynamic Weather Widget (Open-Meteo & Animated Icons)",
    items: [
      {
        target: "src/services/WeatherService.{h,cpp} (new)",
        summary:
          "Async Qt6::Network client for Open-Meteo forecasts and city geocoding search with atomic offline JSON caching (~/.cache/krane-next/weather-cache.json), 12 s timeout, auto-pause when widget is hidden, and °C/°F unit conversion.",
      },
      {
        target: "qml/components/WeatherIcon.qml & qml/assets/weather/*.svg (new)",
        summary:
          "GPU-friendly animated weather icons using 9 static SVG layers derived from the provided single-stroke lavender icon set (clear, partly-cloudy, cloudy, rain, thunderstorm, snow, fog); animations stop completely when hidden or Reduce Motion is enabled.",
      },
      {
        target: "qml/widgets/WeatherWidget.qml (new) & DesktopLayer.qml",
        summary:
          "iPadOS-inspired resizable widget (compact/standard/expanded densities, drag + bottom-right resize handle persisted via ConfigService::setWidgetSize) with clean unconfigured, loading, offline/cached, and retry error states.",
      },
      {
        target: "SettingsWindow.qml, ConfigService & CommandPalette",
        summary:
          "Added dedicated Weather page in Krane Settings (city search & selection, manual refresh, Clear, °C default / °F toggle, high/low toggle, auto-refresh interval 15-120 min, enable/disable switch) plus persistent config keys and Weather Settings palette shortcut.",
      },
    ],
  },
  {
    category: "10.1\" FHD Tablet Sizing System (iPadOS-Referenced)",
    items: [
      {
        target: "qml/theme/Theme.qml, ConfigService & default-config.json",
        summary:
          "Unified tablet sizing tokens for 1920x1200 / 1200x1920: 15px base font with 12/14/15/18/24/50px ramp, balanced 18/22/26/30px icon scale, 44-48px touch targets, 60px toolbars, 64px default dock (clamp 36-84px), 16/10px floating margins, and 20px dock radius.",
      },
      {
        target: "qml/components/*.qml & qml/widgets/*.qml",
        summary:
          "Standardized all 7 reusable controls (ActionButton, ToggleTile, SettingSwitch, SettingDropdown, SegmentedControl, ContextMenu, StyledSlider) and all 4 desktop widgets onto a unified 284px column grid (WeatherWidget 284x154 default).",
      },
      {
        target: "qml/Main.qml & qml/windows/*.qml",
        summary:
          "Applied orientation-aware clamping (isLandscape) and tablet proportions across BottomPanel (64px dock), StartDrawer (540x660), ControlCenter (420px), CommandPalette (600px), NotificationSidebar (420px), and SettingsWindow (920x690 with 236px sidebar and 680px compact breakpoint).",
      },
    ],
  },
  {
    category: "Unified Visual Consistency & Dark/Light Design System",
    items: [
      {
        target: "qml/theme/Theme.qml & ConfigService",
        summary:
          "Centralized Dark and Light semantic color system (colorMode: \"dark\" | \"light\") with coordinated panel, surface, card, control, track, dock chip, border, specular highlight, soft shadow, text contrast, weather accent, and status tint tokens plus live Settings toggle and unit-tested validator.",
      },
      {
        target: "qml/components/WidgetCard.qml & qml/widgets/*.qml",
        summary:
          "Unified every desktop widget (Clock, Weather, Calendar [new], System Monitor, Media) onto a shared 284x152 WidgetCard frame (20px radius, 16px padding, 16px modular grid snapping, 1px top specular highlight, lightweight 3px offset shadow lip with zero blur shaders) and added one-tap Reset Grid.",
      },
      {
        target: "qml/components/*.qml & qml/windows/*.qml",
        summary:
          "Eliminated ad-hoc dark-only alpha hexes across BottomPanel, StartDrawer, ControlCenter, CommandPalette, NotificationSidebar, ToastOverlay, OsdPopup, and SettingsWindow; consolidated all 8 Settings sliders onto shared StyledSlider and replaced the duplicate notification DND switch with SettingSwitch.",
      },
    ],
  },
  {
    category: "Programs / Applications Library Redesign",
    items: [
      {
        target: "src/core/AppIndexService.{h,cpp}",
        summary:
          "Added persistent recently launched app tracking (~/.config/krane-next/recent-apps.json, atomic QSaveFile), relative timestamps, recentApps property, groupedApps() preserving all existing categories, clearRecentApps(), and removeRecentApp().",
      },
      {
        target: "qml/components/ProgramIconTile.qml (new)",
        summary:
          "Created clean flat icon tile rendering original app artwork directly on the open canvas (no pedestals, shadows, bevels, glows, or hover lifts) with subtle hover wash, pin badge, and long-press/right-click context menu signal.",
      },
      {
        target: "qml/windows/StartDrawer.qml, Theme.qml & qml/Main.qml",
        summary:
          "Refined the Programs screen to a calm, flat iPadOS + Dribbble composition on a single lightly translucent panel: minimal segmented Library/Favorites/Recent switcher, flat pill instant Search, subtle bordered Recently used cards with Show more/Clear, collapsible Favorites with flat '+' quick-pin tile, collapsible category rows with More/Less, shared ContextMenu, Light/Dark Theme harmony, and preserved Settings/Lock/Power footer.",
      },
    ],
  },
  {
    category: "Panel Stacking, Bento Widgets, Native Files & Diagnostics",
    items: [
      {
        target: "picom.conf, X11WindowManager, DesktopLayer & BottomPanel",
        summary:
          "Fixed disappearing bottom panel by disabling unredir-if-possible in picom.conf, setting WM_HINTS input=0 on the dock, adding post-map _NET_WM_STATE lowering on DesktopLayer, and re-asserting enforceShellStacking() on boot timers, window/workspace changes, and desktop clicks.",
      },
      {
        target: "ConfigService, DesktopLayer & SettingsWindow",
        summary:
          "Added reactive widgetList Q_PROPERTY as single source of truth shared between Desktop and Settings, prevented duplicate widget instances (re-enables disabled entries instead of cloning), added tall (156x328) bento preset, 148-640 x 140-480 resize bounds, 4-way nudge buttons, and responsive tall layouts for Calendar, Battery, and System Monitor.",
      },
      {
        target: "WeatherIcon, WidgetCard, SysStatsService & SettingsWindow",
        summary:
          "Replaced continuous idle 60 FPS animations with smart burst/cycle ambient motion (smart/continuous/off), cached scaled wallpapers, removed outer clip on WidgetCard, added RSS memory & render loop reporting, and added a Live Diagnostics card (RAM, render loop, Settings FPS, widgets/apps, CPU/Temp).",
      },
      {
        target: "FileManagerService.{h,cpp} & FilesWindow.qml (new)",
        summary:
          "Added lightweight native Qt 6/QML file manager (--toggle-files) with sidebar places + storage bars, clickable breadcrumbs, search filter, grid/list toggle, scaled async image thumbnails, inline create/rename/delete/copy/cut/paste, and one-tap Open in PCManFM-Qt fallback.",
      },
      {
        target: "themerc, krane-next-qt.qss & apply-krane-theme.sh",
        summary:
          "Unified external LXQt/Openbox window decorations with touch-friendly titlebar padding/handles, flat Material geometric Qt QSS stylesheet, session-isolated QT_STYLE_OVERRIDE=Fusion, and backup-first apply-krane-theme.sh that leaves KDE Plasma 6 untouched.",
      },
    ],
  },
];

const TEST_RESULTS = [
  {
    name: "Shell & PKGBUILD syntax (bash -n)",
    detail: "krane-next-autostart.sh, krane-next-session.sh, apply-krane-theme.sh, PKGBUILD, validate_project.sh",
    status: "PASS",
    count: "5 / 5",
  },
  {
    name: "Static project integrity suite (Node.js)",
    detail:
      "JSON schema (incl. ambientAnimations), XML balance, 94 CMake paths, 73 source/QML registrations & braces, Desktop Entry fields, 14 IPC flags, zero TODO/FIXME/Wayland deps, 17 context properties (incl. fileManager), Qt 6.5 QML audit (32 QML files)",
    status: "PASS",
    count: "12 / 12",
  },
  {
    name: "C++20 core logic unit tests (g++ 12.2.0)",
    detail: "Compiled with -std=c++20 -Wall -Wextra -Wpedantic -O2 and executed CoreUtils.h tests (including tall widget preset, ambientAnimations, colorMode, panel visibility, motion clamping/duration, and weather checks)",
    status: "PASS",
    count: "164 / 164",
  },
  {
    name: "Native Qt 6 CMake build & qmllint",
    detail: "Unavailable in audit container (missing cmake, ninja, pkg-config, qmake6, qmllint6, Qt 6 & XCB headers)",
    status: "SKIP",
    count: "Not run",
  },
  {
    name: "D-Bus & MT8183 on-device runtime tests",
    detail: "Unavailable in audit container (missing dbus-send, X11 session, Duet hardware)",
    status: "SKIP",
    count: "Not run",
  },
];

const CMD_DEPS = `sudo pacman -S --needed \\
  cmake ninja gcc pkgconf \\
  qt6-base qt6-declarative qt6-svg \\
  libxcb xcb-util-wm libx11 \\
  pipewire wireplumber \\
  networkmanager bluez upower \\
  xorg-xrandr xorg-xinput polkit \\
  noto-fonts hicolor-icon-theme

# Optional recommended packages
sudo pacman -S --needed \\
  openbox lxqt-session lxqt-policykit \\
  pcmanfm-qt qterminal picom \\
  onboard iio-sensor-proxy \\
  papirus-icon-theme xdg-utils i3lock qt6-tools`;

const CMD_CMAKE = `# Optional backup of existing user configs
mkdir -p ~/krane-backup-$(date +%Y%m%d)
cp -a ~/.config/krane-next ~/.config/openbox ~/krane-backup-$(date +%Y%m%d)/ 2>/dev/null || true

cd krane-next
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \\
  -DCMAKE_INSTALL_PREFIX=/usr -DKRANE_BUILD_TESTS=ON
cmake --build build -j1
ctest --test-dir build --output-on-failure
sudo cmake --install build

# Optional: apply unified KraneNext Openbox theme & Qt QSS (timestamped backup)
/usr/share/krane-next/apply-krane-theme.sh`;

const CMD_MAKEPKG = `cd krane-next
makepkg -si`;

const CMD_INSTALL = `# 1. Test safely in nested X11 (leaves KDE Plasma 6 untouched)
Xephyr :2 -screen 1200x1920 -ac &
DISPLAY=:2 openbox &
DISPLAY=:2 /usr/bin/krane-next

# 2. Standalone login session (SDDM / LightDM)
# Select "Krane Next (Openbox)" (/usr/share/xsessions/krane-next.desktop)

# 3. Optional backlight group fallback
sudo usermod -aG video "$USER"

# 4. Uninstall cleanly
sudo pacman -R krane-next
# or for CMake installs:
sudo xargs rm -f < build/install_manifest.txt`;

const LIMITATIONS = [
  "Audit environment lacked Qt 6, CMake, Ninja, pkg-config, XCB headers, qmllint, and dbus-send — native ARM64 compilation, QML linting, and runtime testing on the Lenovo Chromebook Duet remain required.",
  "NetworkService::findSavedConnectionPath() uses synchronous D-Bus calls on the rare user-triggered path of reconnecting to a saved network with an empty password.",
  "Initial release targets X11 (Openbox). WindowBackend decouples the shell so a Wayland backend can be added later without Wayland-only dependencies today.",
  "PowerService::lockScreen() delegates to loginctl lock-session, xdg-screensaver lock, or i3lock; standalone Openbox requires a configured locker.",
  "TrayService renders top-level com.canonical.dbusmenu items; nested submenus are not expanded in this release.",
  "No full on-screen hardware accelerometer calibration test was possible without physical MT8183 iio-sensor-proxy hardware.",
];

function CodeBlock({ label, code }: { label: string; code: string }) {
  const [copied, setCopied] = useState(false);

  const handleCopy = () => {
    navigator.clipboard?.writeText(code).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    });
  };

  return (
    <div className="rounded-xl border border-slate-800 bg-slate-950/90 overflow-hidden">
      <div className="flex items-center justify-between px-4 py-2 border-b border-slate-800/80 bg-slate-900/60">
        <span className="text-xs font-medium text-slate-300 flex items-center gap-2">
          <Terminal className="w-3.5 h-3.5 text-sky-400" />
          {label}
        </span>
        <button
          onClick={handleCopy}
          className="inline-flex items-center gap-1.5 text-xs text-slate-400 hover:text-slate-100 transition-colors cursor-pointer"
        >
          {copied ? (
            <>
              <Check className="w-3.5 h-3.5 text-emerald-400" />
              Copied
            </>
          ) : (
            <>
              <Copy className="w-3.5 h-3.5" />
              Copy
            </>
          )}
        </button>
      </div>
      <pre className="p-4 text-xs leading-relaxed text-slate-200 overflow-x-auto font-mono">
        {code}
      </pre>
    </div>
  );
}

export default function App() {
  const [active, setActive] = useState<SectionId>("snapshot");

  const tabs: { id: SectionId; label: string; icon: typeof Wrench }[] = [
    { id: "snapshot", label: "Visual Snapshot", icon: Monitor },
    { id: "fixes", label: "Implemented Fixes", icon: Wrench },
    { id: "tests", label: "Test Results", icon: TestTube2 },
    { id: "build", label: "Deps & Build", icon: Package },
    { id: "install", label: "Safe Install", icon: BookOpen },
    { id: "limits", label: "Limitations", icon: AlertTriangle },
  ];

  return (
    <div className="min-h-screen bg-[#0c1117] text-slate-100 selection:bg-sky-500/30">
      <div className="max-w-5xl mx-auto px-5 py-10 sm:py-14 space-y-8">
        {/* Header */}
        <header className="space-y-4">
          <div className="flex flex-wrap items-center gap-2.5 text-xs font-medium text-sky-300">
            <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-md bg-sky-500/10 border border-sky-500/25">
              <Cpu className="w-3.5 h-3.5" />
              ARM64 / MediaTek MT8183
            </span>
            <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-md bg-slate-800/80 border border-slate-700 text-slate-300">
              <Layers className="w-3.5 h-3.5" />
              Qt 6 / QML / X11 Openbox
            </span>
            <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-md bg-emerald-500/10 border border-emerald-500/25 text-emerald-300">
              <ShieldCheck className="w-3.5 h-3.5" />
              Plasma 6 Untouched
            </span>
          </div>

          <div className="space-y-2">
            <h1 className="text-3xl sm:text-4xl font-semibold tracking-tight text-white">
              Krane Next <span className="text-sky-400">v0.2.0</span>
            </h1>
            <p className="text-sm sm:text-base text-slate-400 max-w-3xl leading-relaxed">
              Full engineering audit, gap remediation, packaging, and static validation report for
              the touch-first Linux desktop shell in <code className="text-slate-200">/krane-next</code>,
              targeting the original Lenovo Chromebook Duet (1200×1920, Mali-G72, 4 GB RAM, Arch Linux ARM).
            </p>
          </div>

          {/* Summary metrics */}
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 pt-2">
            {[
              { label: "Source & QML Files", value: "73 registered" },
              { label: "Static Checks", value: "17 / 17 passed" },
              { label: "C++20 Unit Tests", value: "164 / 164 passed" },
              { label: "Qt 6 Native Build", value: "Not run (no Qt 6)" },
            ].map((stat) => (
              <div
                key={stat.label}
                className="rounded-xl border border-slate-800 bg-slate-900/50 px-4 py-3"
              >
                <div className="text-[11px] uppercase tracking-wider text-slate-500">
                  {stat.label}
                </div>
                <div className="text-sm font-semibold text-slate-100 mt-1">{stat.value}</div>
              </div>
            ))}
          </div>
        </header>

        {/* Navigation tabs */}
        <nav className="flex flex-wrap gap-2 border-b border-slate-800 pb-3">
          {tabs.map((tab) => {
            const Icon = tab.icon;
            const isActive = active === tab.id;
            return (
              <button
                key={tab.id}
                onClick={() => setActive(tab.id)}
                className={`inline-flex items-center gap-2 px-3.5 py-2 rounded-lg text-sm font-medium transition-colors cursor-pointer ${
                  isActive
                    ? "bg-sky-500/15 text-sky-300 border border-sky-500/35"
                    : "text-slate-400 hover:text-slate-200 hover:bg-slate-800/60 border border-transparent"
                }`}
              >
                <Icon className="w-4 h-4" />
                {tab.label}
              </button>
            );
          })}
        </nav>

        {/* Content */}
        <main className="space-y-6">
          {active === "snapshot" && (
            <div className="space-y-5">
              <div className="rounded-xl border border-sky-500/25 bg-sky-500/5 px-4 py-3 text-xs sm:text-sm text-sky-200 leading-relaxed">
                Concept renders generated directly from <code className="text-sky-100">Theme.qml</code> and the layout of{" "}
                <code className="text-sky-100">DesktopLayer.qml</code>, <code className="text-sky-100">FilesWindow.qml</code>,{" "}
                <code className="text-sky-100">SettingsWindow.qml</code>, <code className="text-sky-100">CalendarWidget.qml</code>,{" "}
                <code className="text-sky-100">BatteryWidget.qml</code>, <code className="text-sky-100">SystemMonitorWidget.qml</code>,{" "}
                <code className="text-sky-100">WeatherWidget.qml</code>, and <code className="text-sky-100">BottomPanel.qml</code>{" "}
                (not live screenshots captured on the Duet — exact spacing, colors, and controls follow the QML source).
              </div>

              {/* Latest v0.2.0 Bento / Files / Settings & Diagnostics Snapshots */}
              <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                  <span className="text-xs font-medium text-slate-200">
                    Latest — Flat Material Bento Desktop &amp; Persistent Bottom Panel
                  </span>
                  <span className="text-[11px] font-mono text-emerald-400">New</span>
                </div>
                <img
                  src={bentoDesktopSnapshot}
                  alt="Krane Next flat Material geometric bento desktop showing unique Clock, Quick Settings, Weather, tall Calendar, Battery, System, and Media tiles above the persistent bottom dock"
                  referrerPolicy="no-referrer"
                  className="w-full h-auto block"
                />
                <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                  Asymmetric zero-shadow bento layout (<code className="text-slate-300">small</code>, <code className="text-slate-300">medium</code>, <code className="text-slate-300">tall</code>, <code className="text-slate-300">large</code>) backed by reactive <code className="text-slate-300">configService.widgetList</code> (zero duplicate instances) with the persistent bottom panel stacked above the desktop (<code className="text-slate-300">unredir-if-possible = false</code> + <code className="text-slate-300">enforceShellStacking()</code>).
                </figcaption>
              </figure>

              <div className="grid lg:grid-cols-2 gap-5 items-start">
                <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                  <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                    <span className="text-xs font-medium text-slate-200">
                      Latest — Native File Manager (<code className="text-slate-300">FilesWindow.qml</code>)
                    </span>
                    <span className="text-[11px] font-mono text-emerald-400">New</span>
                  </div>
                  <img
                    src={filesWindowSnapshot}
                    alt="Krane Next native flat Material geometric File Manager window with sidebar locations, storage bar, breadcrumb bar, 6 unique folder and thumbnail cards, and Open in PCManFM-Qt fallback button"
                    referrerPolicy="no-referrer"
                    className="w-full h-auto block"
                  />
                  <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                    Lightweight <code className="text-slate-300">FileManagerService</code> + <code className="text-slate-300">FilesWindow.qml</code> (<code className="text-slate-300">--toggle-files</code>) with locations, storage usage bar, breadcrumbs, search filter, grid/list toggle, scaled async thumbnails, inline file actions, and one-tap <code className="text-slate-300">Open in PCManFM-Qt</code> fallback.
                  </figcaption>
                </figure>

                <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                  <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                    <span className="text-xs font-medium text-slate-200">
                      Latest — Settings: Widgets Manager &amp; Live Diagnostics
                    </span>
                    <span className="text-[11px] font-mono text-emerald-400">New</span>
                  </div>
                  <img
                    src={settingsPerfSnapshot}
                    alt="Krane Next Settings window showing the Widgets manager with Small/Medium/Tall/Large presets, 4-way nudge, deduplicated Add Widget Gallery (Added/Enable), and Live Diagnostics metrics"
                    referrerPolicy="no-referrer"
                    className="w-full h-auto block"
                  />
                  <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                    Live-synced widget CRUD with <code className="text-slate-300">Small | Medium | Tall | Large</code> presets, 4-way nudge arrows, deduplicated gallery (<code className="text-slate-300">Add</code> / <code className="text-slate-300">Enable</code> / <code className="text-slate-300">Added</code>), and the MT8183 <code className="text-slate-300">LIVE DIAGNOSTICS</code> readout (Shell RSS RAM, render loop, Settings FPS, widgets/apps).
                  </figcaption>
                </figure>
              </div>

              <div className="pt-2 space-y-4">
                <div className="text-[11px] uppercase tracking-wider text-slate-500 font-medium">
                  Programs / App Library &amp; Earlier Previews
                </div>
                <div className="grid lg:grid-cols-2 gap-5 items-start">
                  <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                    <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                      <span className="text-xs font-medium text-slate-200">
                        Flat Programs / App Library (Light Mode)
                      </span>
                      <span className="text-[11px] font-mono text-slate-400">Clean Flat</span>
                    </div>
                    <img
                      src={programsFlatLightSnapshot}
                      alt="Krane Next refined flat Programs / App Library preview in Light Mode with flat original app icons directly on the open panel, subtle 1px bordered Recently used cards, minimal segmented switcher, pill search, and calm light dock"
                      referrerPolicy="no-referrer"
                      className="w-full h-auto block"
                    />
                    <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                      Calm single translucent panel (<code className="text-slate-300">#EDF1F7</code>) with flat original icons (zero pedestals, shadows, bevels, or glows), thin <code className="text-slate-300">1 px</code> bordered Recently used cards, flat <code className="text-slate-300">Library | Favorites | Recent</code> switcher, pill Search, collapsible Favorites + <code className="text-slate-300">+</code> tile, and category rows.
                    </figcaption>
                  </figure>

                  <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                    <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                      <span className="text-xs font-medium text-slate-200">
                        Flat Programs / App Library (Dark Mode)
                      </span>
                      <span className="text-[11px] font-mono text-slate-400">Clean Flat</span>
                    </div>
                    <img
                      src={programsFlatDarkSnapshot}
                      alt="Krane Next refined flat Programs / App Library preview in Dark Mode with flat original icons directly on the dark slate panel, subtle 1px bordered Recently used cards, minimal footer bar, and dark rounded dock"
                      referrerPolicy="no-referrer"
                      className="w-full h-auto block"
                    />
                    <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                      Matching flat Dark Mode (<code className="text-slate-300">#141A24</code>) relying strictly on typography, alignment, subtle tonal contrast, and whisper-thin <code className="text-slate-300">1 px</code> dividers—ideal for crisp low-overhead rendering on MT8183.
                    </figcaption>
                  </figure>
                </div>

                <div className="text-[11px] uppercase tracking-wider text-slate-500 font-medium pt-2">
                  Earlier Concept Previews
                </div>
                <div className="grid lg:grid-cols-2 gap-5 items-start">
                  <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                    <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                      <span className="text-xs font-medium text-slate-200">
                        Previous — Programs (Light, Spatial Glass Draft)
                      </span>
                      <span className="text-[11px] font-mono text-slate-400">Superseded</span>
                    </div>
                    <img
                      src={programsLightSnapshot}
                      alt="Earlier Krane Next Programs Light Mode draft with floating translucent glass pedestals"
                      referrerPolicy="no-referrer"
                      className="w-full h-auto block"
                    />
                    <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                      Earlier spatial glass exploration prior to removing icon pedestals, drop shadows, bevels, and tinted card stages.
                    </figcaption>
                  </figure>

                  <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                    <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                      <span className="text-xs font-medium text-slate-200">
                        Previous — Programs (Dark, Spatial Glass Draft)
                      </span>
                      <span className="text-[11px] font-mono text-slate-400">Superseded</span>
                    </div>
                    <img
                      src={programsDarkSnapshot}
                      alt="Earlier Krane Next Programs Dark Mode draft with floating translucent glass pedestals"
                      referrerPolicy="no-referrer"
                      className="w-full h-auto block"
                    />
                    <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                      Earlier spatial glass exploration prior to simplifying down to the flat, serene design above.
                    </figcaption>
                  </figure>
                </div>
                <div className="grid lg:grid-cols-2 gap-5 items-start">
                  <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                    <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                      <span className="text-xs font-medium text-slate-200">
                        Unified Dark Mode &amp; Krane Settings
                      </span>
                      <span className="text-[11px] font-mono text-slate-400">colorMode: "dark"</span>
                    </div>
                    <img
                      src={unifiedDarkSnapshot}
                      alt="Krane Next updated Dark Mode preview showing the uniform 2-column widget grid (Clock, Weather, Calendar, System Monitor, Media), Krane Settings Appearance page with Color Theme toggle, and floating rounded bottom dock"
                      referrerPolicy="no-referrer"
                      className="w-full h-auto block"
                    />
                    <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                      Calm slate gradient (<code className="text-slate-300">#0F1724</code> → <code className="text-slate-300">#0C131E</code>), uniform <code className="text-slate-300">284×152</code> <code className="text-slate-300">WidgetCard</code> grid with 1 px top specular highlight &amp; soft offset shadows, new Calendar widget, Settings <code className="text-slate-300">Dark | Light</code> toggle, shared <code className="text-slate-300">StyledSlider</code>s, and floating dock.
                    </figcaption>
                  </figure>

                  <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                    <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                      <span className="text-xs font-medium text-slate-200">
                        Unified Light Mode &amp; Control Center
                      </span>
                      <span className="text-[11px] font-mono text-slate-400">colorMode: "light"</span>
                    </div>
                    <img
                      src={unifiedLightSnapshot}
                      alt="Krane Next updated Light Mode preview showing the daylight mist desktop, unified white translucent widget grid, Light Control Center popover with quick toggles and sliders, and light floating dock"
                      referrerPolicy="no-referrer"
                      className="w-full h-auto block"
                    />
                    <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                      Daylight mist gradient (<code className="text-slate-300">#E8EEF7</code> → <code className="text-slate-300">#CFD9EA</code>), matching translucent white widgets (<code className="text-slate-300">#E8FFFFFF</code>) with violet weather icon (<code className="text-slate-300">#6D4EC6</code>), unified Control Center tiles &amp; sliders, and light floating dock.
                    </figcaption>
                  </figure>
                </div>
                <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                  <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                    <span className="text-xs font-medium text-slate-200">
                      Previous — Dynamic Weather Widget, Krane Settings &amp; Floating Dock
                    </span>
                    <span className="text-[11px] font-mono text-slate-400">Qt 6 / Open-Meteo</span>
                  </div>
                  <img
                    src={weatherSettingsSnapshot}
                    alt="Krane Next concept preview featuring the Dynamic Weather Widget with custom lavender line-art icon, Krane Settings Weather page, and floating rounded bottom dock"
                    referrerPolicy="no-referrer"
                    className="w-full h-auto block"
                  />
                  <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                    Shows the resizable Weather widget using the single-stroke lavender icon style (<code className="text-slate-300">#B79CED</code>), the Krane Settings sidebar (<code className="text-slate-300">Appearance</code>, <code className="text-slate-300">Bottom Panel</code>, <code className="text-slate-300">Animations</code>, <code className="text-slate-300">Weather</code>, <code className="text-slate-300">Display &amp; Tablet</code>) with Open-Meteo city search, and the floating rounded dock with active indicator bar.
                  </figcaption>
                </figure>
              </div>

              <div className="grid lg:grid-cols-[1.55fr_1fr] gap-5 items-start">
                <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                  <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                    <span className="text-xs font-medium text-slate-200">
                      Landscape Mode (1920×1200) — Start Drawer Open
                    </span>
                    <span className="text-[11px] font-mono text-slate-400">Qt 6 / Openbox</span>
                  </div>
                  <img
                    src={landscapeSnapshot}
                    alt="Krane Next v0.2.0 landscape concept preview with Clock, System Monitor, Media widgets, Start Drawer, and bottom taskbar"
                    referrerPolicy="no-referrer"
                    className="w-full h-auto block"
                  />
                  <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                    Dark slate translucent surfaces (<code className="text-slate-300">#141921</code> panel, <code className="text-slate-300">#2196F3</code> primary, <code className="text-slate-300">#00BCD4</code> accent) with the 4-dot Remix Start emblem, pinned apps, active window indicator bar, workspace pills, OSK toggle, status cluster, and notification badge.
                  </figcaption>
                </figure>

                <figure className="rounded-2xl border border-slate-800 bg-slate-900/50 overflow-hidden">
                  <div className="px-4 py-2.5 border-b border-slate-800/80 bg-slate-900/70 flex items-center justify-between">
                    <span className="text-xs font-medium text-slate-200">
                      Portrait Mode (1200×1920) — Control Center
                    </span>
                    <span className="text-[11px] font-mono text-slate-400">Touch Mode</span>
                  </div>
                  <img
                    src={portraitSnapshot}
                    alt="Krane Next v0.2.0 portrait tablet concept preview with Control Center quick toggles, volume/mic/brightness sliders, and touch-friendly taskbar"
                    referrerPolicy="no-referrer"
                    className="w-full h-auto block"
                  />
                  <figcaption className="px-4 py-3 text-xs text-slate-400 leading-relaxed">
                    Native Duet portrait orientation showing quick toggles (Wi-Fi, Bluetooth, Rotate, Keyboard, DND, Widgets), PipeWire/WirePlumber volume &amp; mic sliders, MT8183 brightness slider, MPRIS media strip, and lock/settings header controls.
                  </figcaption>
                </figure>
              </div>
            </div>
          )}

          {active === "fixes" && (
            <div className="space-y-5">
              {FIX_GROUPS.map((group) => (
                <section
                  key={group.category}
                  className="rounded-2xl border border-slate-800 bg-slate-900/40 overflow-hidden"
                >
                  <div className="px-5 py-3.5 border-b border-slate-800/80 bg-slate-900/70">
                    <h2 className="text-sm font-semibold text-white">{group.category}</h2>
                  </div>
                  <div className="divide-y divide-slate-800/70">
                    {group.items.map((item) => (
                      <div key={item.target} className="px-5 py-3.5 grid sm:grid-cols-[240px_1fr] gap-2 sm:gap-4">
                        <code className="text-xs text-sky-300 font-mono break-all">
                          {item.target}
                        </code>
                        <p className="text-sm text-slate-300 leading-relaxed">{item.summary}</p>
                      </div>
                    ))}
                  </div>
                </section>
              ))}
            </div>
          )}

          {active === "tests" && (
            <section className="rounded-2xl border border-slate-800 bg-slate-900/40 overflow-hidden">
              <div className="px-5 py-3.5 border-b border-slate-800/80 bg-slate-900/70">
                <h2 className="text-sm font-semibold text-white">
                  Honest Verification Results
                </h2>
              </div>
              <div className="divide-y divide-slate-800/70">
                {TEST_RESULTS.map((t) => (
                  <div key={t.name} className="px-5 py-4 flex items-start justify-between gap-4">
                    <div className="flex items-start gap-3">
                      {t.status === "PASS" ? (
                        <CheckCircle2 className="w-5 h-5 text-emerald-400 shrink-0 mt-0.5" />
                      ) : (
                        <AlertTriangle className="w-5 h-5 text-amber-400 shrink-0 mt-0.5" />
                      )}
                      <div>
                        <div className="text-sm font-medium text-white">{t.name}</div>
                        <div className="text-xs text-slate-400 mt-0.5 leading-relaxed">
                          {t.detail}
                        </div>
                      </div>
                    </div>
                    <span
                      className={`text-xs font-mono shrink-0 px-2 py-1 rounded-md border ${
                        t.status === "PASS"
                          ? "bg-emerald-500/10 text-emerald-300 border-emerald-500/25"
                          : "bg-amber-500/10 text-amber-300 border-amber-500/25"
                      }`}
                    >
                      {t.count}
                    </span>
                  </div>
                ))}
              </div>
            </section>
          )}

          {active === "build" && (
            <div className="space-y-5">
              <CodeBlock label="Arch Linux ARM Dependencies (pacman)" code={CMD_DEPS} />
              <CodeBlock label="CMake + Ninja Build & CTest" code={CMD_CMAKE} />
              <CodeBlock label="Arch Package Build (PKGBUILD v0.2.0)" code={CMD_MAKEPKG} />
            </div>
          )}

          {active === "install" && (
            <div className="space-y-5">
              <div className="rounded-xl border border-emerald-500/25 bg-emerald-500/5 px-5 py-4 text-sm text-emerald-200 leading-relaxed">
                <strong>KDE Plasma 6 Protection:</strong> The updated{" "}
                <code className="text-emerald-100">krane-next-autostart.sh</code> refuses to stop
                panel/notification daemons if a Plasma session is detected, and{" "}
                <code className="text-emerald-100">krane-next-session.desktop</code> registers an
                isolated <em>Krane Next (Openbox)</em> XSession alongside Plasma.
              </div>
              <CodeBlock label="Migration-Safe Testing, Session Setup & Uninstall" code={CMD_INSTALL} />
            </div>
          )}

          {active === "limits" && (
            <section className="rounded-2xl border border-slate-800 bg-slate-900/40 divide-y divide-slate-800/70 overflow-hidden">
              {LIMITATIONS.map((lim, i) => (
                <div key={i} className="px-5 py-4 flex items-start gap-3">
                  <AlertTriangle className="w-4 h-4 text-amber-400 shrink-0 mt-1" />
                  <p className="text-sm text-slate-300 leading-relaxed">{lim}</p>
                </div>
              ))}
            </section>
          )}
        </main>

        <footer className="pt-4 border-t border-slate-800/80 text-xs text-slate-500 flex flex-wrap justify-between gap-2">
          <span>Repository source updated directly under /krane-next</span>
          <span>Target: Google Krane / Arch Linux ARM (aarch64) / X11</span>
        </footer>
      </div>
    </div>
  );
}
