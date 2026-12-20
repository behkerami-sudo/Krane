#!/usr/bin/env bash
# Static validation suite for Krane Next (runs without Qt 6 or X11 display).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAILS=0
CHECKS=0

pass() {
    CHECKS=$((CHECKS + 1))
    echo "[PASS] $1"
}

fail() {
    CHECKS=$((CHECKS + 1))
    FAILS=$((FAILS + 1))
    echo "[FAIL] $1" >&2
}

# 1. Shell script & PKGBUILD syntax checks
for f in "$ROOT_DIR/config/krane-next-autostart.sh" "$ROOT_DIR/config/krane-next-session.sh" "$ROOT_DIR/config/apply-krane-theme.sh" "$ROOT_DIR/config/krane-update-helper" "$ROOT_DIR/PKGBUILD" "$ROOT_DIR/tests/validate_project.sh"; do
    if bash -n "$f"; then
        pass "bash -n $(basename "$f")"
    else
        fail "bash -n $(basename "$f")"
    fi
done

# 2. JSON & XML validation via Node.js
node -e '
const fs = require("fs");
const path = require("path");
const root = process.argv[1];
let fails = 0;
let checks = 0;
function ok(msg) { checks++; console.log("[PASS] " + msg); }
function bad(msg) { checks++; fails++; console.error("[FAIL] " + msg); }

// 2a. Validate default-config.json
try {
    const cfg = JSON.parse(fs.readFileSync(path.join(root, "config/default-config.json"), "utf8"));
    const requiredKeys = [
        "pinnedApps", "colorMode", "fontFamily", "fontSize", "fontScale", "iconTheme",
        "panelVisibility", "panelPosition", "panelHeight", "panelIconSize", "panelOpacity",
        "panelWidthPercent", "panelFloating",
        "panelHorizontalMargin", "panelBottomMargin", "panelCornerRadius",
        "panelShowRunningApps", "panelShowPinnedApps", "panelIconAlignment",
        "panelShowActiveIndicator", "panelShowClock", "panelShowLauncher", "panelShowTray",
        "windowTitleBarHeight", "windowControlSize", "windowRoundedCorners", "windowCloseRedHover",
        "showWindowLabels", "use24HourClock",
        "doNotDisturb", "accentColor", "wallpaperPath", "wallpaperFit",
        "wallpaperDir", "slideshowSeconds", "showWidgets", "touchMode",
        "animationsEnabled", "ambientAnimations", "animationIntensity", "animationSpeed", "reduceMotion",
        "autoRotate", "rotation", "keyboardCommand",
        "weatherCity", "weatherCountry", "weatherLatitude", "weatherLongitude",
        "weatherUnit", "weatherRefreshMinutes", "weatherShowHighLow",
        "widgets"
    ];
    const missing = requiredKeys.filter(k => !(k in cfg));
    if (missing.length === 0) ok("default-config.json schema complete");
    else bad("default-config.json missing keys: " + missing.join(", "));
} catch (e) {
    bad("default-config.json invalid JSON: " + e.message);
}

// 2b. Validate openbox-rc-snippet.xml well-formedness (wrapped in dummy root)
try {
    const xml = fs.readFileSync(path.join(root, "config/openbox-rc-snippet.xml"), "utf8")
        .replace(/<!--[\s\S]*?-->/g, "");
    const tagRe = /<\/?([a-zA-Z0-9:_-]+)(\s[^>]*)?\/?>/g;
    const stack = [];
    let m;
    let xmlOk = true;
    while ((m = tagRe.exec(xml)) !== null) {
        const raw = m[0];
        const tag = m[1];
        if (raw.endsWith("/>")) continue;
        if (raw.startsWith("</")) {
            if (stack.pop() !== tag) { xmlOk = false; bad("XML mismatched closing tag: " + raw); break; }
        } else {
            stack.push(tag);
        }
    }
    if (xmlOk && stack.length === 0) ok("openbox-rc-snippet.xml balanced tags");
    else if (xmlOk) bad("openbox-rc-snippet.xml unclosed tags: " + stack.join(", "));
} catch (e) {
    bad("openbox-rc-snippet.xml read error: " + e.message);
}

// 2c. Verify every file listed in CMakeLists.txt exists
const cmake = fs.readFileSync(path.join(root, "CMakeLists.txt"), "utf8");
const refs = [...cmake.matchAll(/(?:src|qml|config)\/[A-Za-z0-9._\/-]+/g)].map(m => m[0]);
const uniqueRefs = [...new Set(refs)];
let missingFiles = [];
for (const ref of uniqueRefs) {
    if (!fs.existsSync(path.join(root, ref))) missingFiles.push(ref);
}
if (missingFiles.length === 0) ok(`CMakeLists.txt references exist (${uniqueRefs.length} files)`);
else bad("CMakeLists.txt missing files: " + missingFiles.join(", "));

// 2d. Verify every .cpp/.h/.qml file under src/ and qml/ is listed in CMakeLists.txt
function walk(dir) {
    let out = [];
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
        const p = path.join(dir, ent.name);
        if (ent.isDirectory()) out = out.concat(walk(p));
        else if (/\.(cpp|h|qml)$/.test(ent.name)) out.push(path.relative(root, p));
    }
    return out;
}
const allSources = walk(path.join(root, "src")).concat(walk(path.join(root, "qml")));
const unlisted = allSources.filter(s => !cmake.includes(s));
if (unlisted.length === 0) ok(`All src/ and qml/ files registered in CMakeLists.txt (${allSources.length} files)`);
else bad("Unlisted files in CMakeLists.txt: " + unlisted.join(", "));

// 2e. Basic brace balance & import check for QML and C++ files
function stripStringsAndComments(code) {
    let out = "";
    let i = 0;
    while (i < code.length) {
        if (code[i] === "/" && code[i + 1] === "/") {
            while (i < code.length && code[i] !== "\n") i++;
        } else if (code[i] === "/" && code[i + 1] === "*") {
            i += 2;
            while (i < code.length && !(code[i] === "*" && code[i + 1] === "/")) i++;
            i += 2;
        } else if (code[i] === "\"" || code[i] === "\x27") {
            const q = code[i++];
            while (i < code.length && code[i] !== q) {
                if (code[i] === "\\") i++;
                i++;
            }
            i++;
        } else {
            out += code[i++];
        }
    }
    return out;
}

let braceErrors = [];
for (const rel of allSources) {
    const raw = fs.readFileSync(path.join(root, rel), "utf8");
    const stripped = stripStringsAndComments(raw);
    let depth = 0;
    for (const ch of stripped) {
        if (ch === "{") depth++;
        else if (ch === "}") depth--;
        if (depth < 0) break;
    }
    if (depth !== 0) braceErrors.push(`${rel} (balance=${depth})`);
}
if (braceErrors.length === 0) ok(`Brace balance valid across ${allSources.length} C++/QML files`);
else bad("Brace mismatch in: " + braceErrors.join(", "));

// 2f. Verify desktop entries have required keys and matching Exec targets
for (const de of ["config/krane-next.desktop", "config/krane-next-session.desktop"]) {
    const txt = fs.readFileSync(path.join(root, de), "utf8");
    if (txt.includes("[Desktop Entry]") && /^Name=/m.test(txt) && /^Exec=/m.test(txt) && /^Type=Application/m.test(txt)) {
        ok(`${de} required fields present`);
    } else {
        bad(`${de} missing required Desktop Entry fields`);
    }
}

// 2g. Verify IPC flags mentioned in openbox-rc-snippet.xml and README.md exist in main.cpp
const mainCpp = fs.readFileSync(path.join(root, "src/main.cpp"), "utf8");
const obXml = fs.readFileSync(path.join(root, "config/openbox-rc-snippet.xml"), "utf8");
const obFlags = [...new Set([...obXml.matchAll(/krane-next\s+(--[a-z-]+)/g)].map(m => m[1]))];
const missingFlags = obFlags.filter(flag => !mainCpp.includes(`"${flag.slice(2)}"`) && !mainCpp.includes(flag));
if (missingFlags.length === 0) ok(`Openbox IPC flags supported in main.cpp (${obFlags.length} flags)`);
else bad("Openbox IPC flags missing in main.cpp: " + missingFlags.join(", "));

// 2h. Verify no TODO/FIXME placeholders or forbidden Wayland-only deps remain
let todos = [];
for (const rel of allSources) {
    const raw = fs.readFileSync(path.join(root, rel), "utf8");
    if (/\b(TODO|FIXME|HACK|XXX)\b/.test(raw)) todos.push(rel);
}
if (todos.length === 0) ok("No TODO/FIXME/HACK markers in src/ or qml/");
else bad("Remaining TODO/FIXME markers in: " + todos.join(", "));

if (/wayland|layer-shell|zwlr_/i.test(cmake)) {
    bad("Wayland-only dependency found in CMakeLists.txt");
} else {
    ok("No Wayland-only dependencies in CMakeLists.txt");
}

if (cmake.includes("NO_RESOURCE_TARGET_PATH")) {
    bad("NO_RESOURCE_TARGET_PATH must remain removed from CMakeLists.txt");
} else {
    ok("NO_RESOURCE_TARGET_PATH absent from CMakeLists.txt");
}

let badNativeIface = [];
for (const rel of allSources.filter(f => /\.(cpp|h)$/.test(f))) {
    const raw = stripStringsAndComments(fs.readFileSync(path.join(root, rel), "utf8"));
    if (raw.includes("QGuiApplication::nativeInterface")) badNativeIface.push(rel);
}
if (badNativeIface.length === 0) {
    ok("No broken QGuiApplication::nativeInterface calls in src/");
} else {
    bad("Broken QGuiApplication::nativeInterface call in: " + badNativeIface.join(", "));
}

// 2i. Verify context properties used in QML are registered in main.cpp
const registeredProps = new Set([...mainCpp.matchAll(/setContextProperty\s*\(\s*QStringLiteral\("([^"]+)"\)/g)].map(m => m[1]));
const knownGlobals = ["configService", "shellState", "windowManager", "appIndex", "sysStats", "notificationService", "trayService", "mprisService", "powerService", "audioService", "brightnessService", "networkService", "bluetoothService", "displayService", "keyboardService", "weatherService", "fileManager", "updateManager"];
const missingCtx = knownGlobals.filter(g => !registeredProps.has(g));
if (missingCtx.length === 0) ok(`All ${knownGlobals.length} QML context properties registered in main.cpp`);
else bad("Missing context properties in main.cpp: " + missingCtx.join(", "));

// 2j. Verify QML references to C++ Q_PROPERTY/Q_INVOKABLE names for key new APIs
const qmlText = allSources.filter(f => f.endsWith(".qml")).map(f => fs.readFileSync(path.join(root, f), "utf8")).join("\n");
const expectedBindings = [
    "displayService.rotateNext()",
    "displayService.toggleAutoRotate()",
    "keyboardService.toggle()",
    "powerService.lockScreen()",
    "appIndex.copyToClipboard(",
    "networkService.disconnectWifi()",
    "bluetoothService.toggleDeviceConnection(",
    "trayService.triggerMenuItem(",
    "Theme.motionActive",
    "property: \"colorMode\"",
    "Theme.touchMode",
    "shellState.openSettings(",
    "configService.colorMode",
    "configService.resetAppearanceDefaults()",
    "configService.resetWidgetLayout()",
    "configService.panelVisibility",
    "configService.reduceMotion",
    "configService.animationIntensity",
    "configService.animationSpeed",
    "windowManager.openAppWindowCount",
    "weatherService.searchCities(",
    "weatherService.refresh(",
    "weatherService.conditionCategory",
    "configService.setWeatherLocation(",
    "configService.setWidgetSize(",
    "configService.addWidget(",
    "configService.widgetCatalog()",
    "configService.widgetList",
    "configService.applyReferenceShowcaseLayout()",
    "configService.ambientAnimations",
    "windowManager.enforceShellStacking(",
    "fileManager.openInPcmanfm()",
    "configService.applySystemTheme(",
    "configService.lastSystemThemeStatus",
    "Theme.windowActiveBar",
    "Theme.animSheet",
    "updateManager.checkForUpdates()",
    "updateManager.startDownloadAndInstall()",
    "updateManager.rollbackToPrevious()",
    "updateManager.restartDesktop()",
    "windowManager.raiseWindow(",
    "appIndex.recentApps",
    "appIndex.groupedApps(",
    "appIndex.clearRecentApps()",
    "appIndex.removeRecentApp("
];
const missingBindings = expectedBindings.filter(b => !qmlText.includes(b));
if (missingBindings.length === 0) ok("Key new C++/QML bindings wired in QML");
else bad("Unwired bindings in QML: " + missingBindings.join(", "));

// 2k. Verify unified Openbox Light/Dark themes (with XBM buttons), Qt QSS, and LXQt theme assets exist
const themeAssets = [
    "config/openbox-theme/KraneNext/openbox-3/themerc",
    "config/openbox-theme/KraneNext/openbox-3/close.xbm",
    "config/openbox-theme/KraneNext/openbox-3/iconify.xbm",
    "config/openbox-theme/KraneNext/openbox-3/max.xbm",
    "config/openbox-theme/KraneNext/openbox-3/max_toggled.xbm",
    "config/openbox-theme/KraneNext-Dark/openbox-3/themerc",
    "config/openbox-theme/KraneNext-Dark/openbox-3/close.xbm",
    "config/openbox-theme/KraneNext-Dark/openbox-3/iconify.xbm",
    "config/openbox-theme/KraneNext-Dark/openbox-3/max.xbm",
    "config/openbox-theme/KraneNext-Dark/openbox-3/max_toggled.xbm",
    "config/krane-next-qt.qss",
    "config/krane-next-qt-dark.qss",
    "config/lxqt-theme/KraneNext/lxqt-config.qss",
    "config/lxqt-theme/KraneNext/lxqt-notificationd.qss",
    "config/lxqt-theme/KraneNext/lxqt-runner.qss",
    "config/lxqt-theme/KraneNext/lxqt-panel.qss",
    "config/lxqt-theme/KraneNext/wallpaper.cfg"
];
const missingThemeAssets = themeAssets.filter(a => !fs.existsSync(path.join(root, a)));
if (missingThemeAssets.length === 0) ok(`Unified OS theme assets complete (${themeAssets.length} files)`);
else bad("Missing unified OS theme assets: " + missingThemeAssets.join(", "));

console.log(`Node static checks: ${checks - fails}/${checks} passed`);
process.exit(fails === 0 ? 0 : 1);
' "$ROOT_DIR" || FAILS=$((FAILS + 1))

# 3. Compile & run standalone C++20 core logic tests if g++ is available
if command -v g++ >/dev/null 2>&1; then
    TMP_BIN="$(mktemp /tmp/krane_core_test.XXXXXX)"
    trap 'rm -f "$TMP_BIN"' EXIT
    if g++ -std=c++20 -Wall -Wextra -Wpedantic -O2 -I"$ROOT_DIR/src" "$ROOT_DIR/tests/core_logic_test.cpp" -o "$TMP_BIN"; then
        pass "g++ -std=c++20 compile core_logic_test.cpp"
        if "$TMP_BIN"; then
            pass "core_logic_test execution"
        else
            fail "core_logic_test execution"
        fi
    else
        fail "g++ -std=c++20 compile core_logic_test.cpp"
    fi
else
    echo "[SKIP] g++ not available; skipped core_logic_test"
fi

echo "Validation summary: failures=$FAILS"
exit "$FAILS"
