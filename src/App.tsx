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
} from "lucide-react";

type SectionId = "fixes" | "tests" | "build" | "install" | "limits";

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
];

const TEST_RESULTS = [
  {
    name: "Shell & PKGBUILD syntax (bash -n)",
    detail: "krane-next-autostart.sh, krane-next-session.sh, PKGBUILD, validate_project.sh",
    status: "PASS",
    count: "4 / 4",
  },
  {
    name: "Static project integrity suite (Node.js)",
    detail:
      "JSON schema, XML balance, 65 CMake paths, 56 source/QML registrations & braces, Desktop Entry fields, 13 IPC flags, zero TODO/FIXME/Wayland deps, 15 context properties, key QML bindings",
    status: "PASS",
    count: "12 / 12",
  },
  {
    name: "C++20 core logic unit tests (g++ 12.2.0)",
    detail: "Compiled with -std=c++20 -Wall -Wextra -Wpedantic -O2 and executed CoreUtils.h tests",
    status: "PASS",
    count: "54 / 54",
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

const CMD_CMAKE = `cd krane-next
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \\
  -DCMAKE_INSTALL_PREFIX=/usr -DKRANE_BUILD_TESTS=ON
cmake --build build
ctest --test-dir build --output-on-failure
sudo cmake --install build`;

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
  const [active, setActive] = useState<SectionId>("fixes");

  const tabs: { id: SectionId; label: string; icon: typeof Wrench }[] = [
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
              { label: "Source & QML Files", value: "56 registered" },
              { label: "Static Checks", value: "16 / 16 passed" },
              { label: "C++20 Unit Tests", value: "54 / 54 passed" },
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
