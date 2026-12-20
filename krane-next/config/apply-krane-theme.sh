#!/usr/bin/env bash
# Safely applies the unified Krane Next visual identity across Openbox, LXQt,
# and external Qt/LXQt apps (PCManFM-Qt, LXQt Settings, QFileDialog, QTerminal).
#
# Usage:
#   apply-krane-theme.sh [--mode light|dark]
#   apply-krane-theme.sh --rollback
#
# Always creates timestamped backups before modifying user config files.
# Completely isolated from KDE Plasma 6 (never reads or edits ~/.config/plasma* or ~/.config/kde*).

set -euo pipefail

MODE="light"
DO_ROLLBACK=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --mode)
            if [[ $# -lt 2 ]]; then
                echo "[ERR] --mode requires 'light' or 'dark'." >&2
                exit 2
            fi
            MODE="${2,,}"
            shift 2
            ;;
        --rollback)
            DO_ROLLBACK=1
            shift
            ;;
        -h|--help)
            cat <<'USAGE'
Usage: apply-krane-theme.sh [--mode light|dark] | [--rollback]
  --mode light   Apply KraneNext light Openbox + Qt/LXQt theme (default)
  --mode dark    Apply KraneNext-Dark Openbox + Qt/LXQt theme
  --rollback     Restore the most recent backed-up user configuration files
USAGE
            exit 0
            ;;
        *)
            echo "[ERR] Unknown option: $1" >&2
            exit 2
            ;;
    esac
done

if [[ "$MODE" != "light" && "$MODE" != "dark" ]]; then
    echo "[ERR] Invalid mode '$MODE'. Expected 'light' or 'dark'." >&2
    exit 2
fi

STAMP="$(date +%Y%m%d-%H%M%S)"
DATA_DIR="/usr/share/krane-next"
SYS_THEMES_ROOT="/usr/share/themes"
USER_THEMES_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/themes"
USER_LXQT_THEMES="${XDG_DATA_HOME:-$HOME/.local/share}/lxqt/themes"
OB_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/openbox/rc.xml"
LXQT_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/lxqt/lxqt.conf"
QT6CT_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qt6ct.conf"
QT6CT_QSS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qss"
KRANE_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/krane-next"
BACKUP_ROOT="$KRANE_CFG_DIR/backups"

# Rollback mode: restore latest timestamped backup snapshot
if [[ "$DO_ROLLBACK" -eq 1 ]]; then
    if [[ ! -d "$BACKUP_ROOT" ]]; then
        echo "[INFO] No backups found in $BACKUP_ROOT."
        exit 0
    fi
    LATEST="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1 || true)"
    if [[ -z "$LATEST" ]]; then
        echo "[INFO] No backup snapshots found in $BACKUP_ROOT."
        exit 0
    fi
    echo "[INFO] Restoring snapshot: $LATEST"
    for entry in "rc.xml:$OB_CFG" "lxqt.conf:$LXQT_CFG" "qt6ct.conf:$QT6CT_CFG"; do
        name="${entry%%:*}"
        dest="${entry#*:}"
        if [[ -f "$LATEST/$name" ]]; then
            mkdir -p "$(dirname "$dest")"
            cp -p "$LATEST/$name" "$dest"
            echo "[OK] Restored $dest"
        fi
    done
    if command -v openbox >/dev/null 2>&1 && [[ -n "${DISPLAY:-}" ]]; then
        openbox --reconfigure >/dev/null 2>&1 || true
        echo "[OK] Reloaded Openbox"
    fi
    echo "[DONE] Rollback completed from $LATEST"
    exit 0
fi

# Resolve source directory when running directly from repository checkout
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -d "$SCRIPT_DIR/openbox-theme/KraneNext/openbox-3" ]]; then
    SRC_OB_ROOT="$SCRIPT_DIR/openbox-theme"
    SRC_QSS_LIGHT="$SCRIPT_DIR/krane-next-qt.qss"
    SRC_QSS_DARK="$SCRIPT_DIR/krane-next-qt-dark.qss"
    SRC_LXQT_THEME="$SCRIPT_DIR/lxqt-theme/KraneNext"
else
    SRC_OB_ROOT="$SYS_THEMES_ROOT"
    SRC_QSS_LIGHT="$DATA_DIR/krane-next-qt.qss"
    SRC_QSS_DARK="$DATA_DIR/krane-next-qt-dark.qss"
    SRC_LXQT_THEME="/usr/share/lxqt/themes/KraneNext"
fi

OB_THEME_NAME="KraneNext"
ACTIVE_QSS_SRC="$SRC_QSS_LIGHT"
if [[ "$MODE" == "dark" ]]; then
    OB_THEME_NAME="KraneNext-Dark"
    ACTIVE_QSS_SRC="$SRC_QSS_DARK"
fi

SNAP_DIR="$BACKUP_ROOT/$STAMP"
backup_file() {
    local target="$1"
    local label="$2"
    if [[ -f "$target" ]]; then
        mkdir -p "$SNAP_DIR"
        cp -p "$target" "$SNAP_DIR/$label"
        cp -p "$target" "${target}.bak-${STAMP}"
        echo "[OK] Backed up $target -> $SNAP_DIR/$label"
    fi
}

# 1. Install KraneNext (Light) & KraneNext-Dark Openbox themes (with custom XBM buttons)
for ob_name in KraneNext KraneNext-Dark; do
    src_dir="$SRC_OB_ROOT/$ob_name/openbox-3"
    dst_dir="$USER_THEMES_ROOT/$ob_name/openbox-3"
    if [[ -d "$src_dir" ]]; then
        mkdir -p "$dst_dir"
        cp -f "$src_dir/themerc" "$dst_dir/themerc"
        for xbm in "$src_dir"/*.xbm; do
            if [[ -f "$xbm" ]]; then
                cp -f "$xbm" "$dst_dir/"
            fi
        done
        echo "[OK] Installed Openbox theme $ob_name to $dst_dir"
    else
        echo "[WARN] Openbox source dir not found: $src_dir" >&2
    fi
done

# 2. Install flat Qt Widgets stylesheets (Light + Dark + active.qss)
mkdir -p "$KRANE_CFG_DIR" "$QT6CT_QSS_DIR"
if [[ -f "$SRC_QSS_LIGHT" ]]; then
    cp -f "$SRC_QSS_LIGHT" "$KRANE_CFG_DIR/krane-next-qt.qss"
    cp -f "$SRC_QSS_LIGHT" "$QT6CT_QSS_DIR/krane-next-light.qss"
fi
if [[ -f "$SRC_QSS_DARK" ]]; then
    cp -f "$SRC_QSS_DARK" "$KRANE_CFG_DIR/krane-next-qt-dark.qss"
    cp -f "$SRC_QSS_DARK" "$QT6CT_QSS_DIR/krane-next-dark.qss"
fi
if [[ -f "$ACTIVE_QSS_SRC" ]]; then
    cp -f "$ACTIVE_QSS_SRC" "$KRANE_CFG_DIR/active.qss"
    cp -f "$ACTIVE_QSS_SRC" "$QT6CT_QSS_DIR/krane-next-active.qss"
    echo "[OK] Installed active Qt stylesheet ($MODE) to $QT6CT_QSS_DIR/krane-next-active.qss"
fi

# 3. Install matching LXQt theme package (user-local, Plasma 6 untouched)
if [[ -d "$SRC_LXQT_THEME" ]]; then
    mkdir -p "$USER_LXQT_THEMES/KraneNext"
    cp -f "$SRC_LXQT_THEME"/* "$USER_LXQT_THEMES/KraneNext/"
    echo "[OK] Installed LXQt theme package to $USER_LXQT_THEMES/KraneNext"
fi

# 4. Safely update Openbox rc.xml (with backup)
if [[ -f "$OB_CFG" ]]; then
    if command -v python3 >/dev/null 2>&1; then
        backup_file "$OB_CFG" "rc.xml"
        python3 - "$OB_CFG" "$OB_THEME_NAME" <<'PY'
import sys
import xml.etree.ElementTree as ET

rc_path = sys.argv[1]
theme_name = sys.argv[2]
ET.register_namespace("", "http://openbox.org/3.4/rc")
tree = ET.parse(rc_path)
root = tree.getroot()

ns = ""
if root.tag.startswith("{"):
    ns = root.tag.split("}")[0] + "}"

theme = root.find(f"{ns}theme")
if theme is None:
    theme = ET.SubElement(root, f"{ns}theme")

def set_child(parent, tag, value):
    el = parent.find(f"{ns}{tag}")
    if el is None:
        el = ET.SubElement(parent, f"{ns}{tag}")
    el.text = value

set_child(theme, "name", theme_name)
set_child(theme, "titleLayout", "NLIMC")

for place in ("ActiveWindow", "InactiveWindow", "MenuHeader", "MenuItem", "ActiveOnScreenDisplay", "InactiveOnScreenDisplay"):
    font = None
    for el in theme.findall(f"{ns}font"):
        if el.get("place") == place:
            font = el
            break
    if font is None:
        font = ET.SubElement(theme, f"{ns}font", {"place": place})
    set_child(font, "name", "Noto Sans")
    set_child(font, "size", "10")
    set_child(font, "weight", "Bold" if place == "ActiveWindow" else "Normal")
    set_child(font, "slant", "Normal")

tree.write(rc_path, encoding="utf-8", xml_declaration=True)
PY
        echo "[OK] Updated Openbox rc.xml -> $OB_THEME_NAME (NLIMC, Noto Sans)"
    else
        echo "[WARN] python3 not found; set <theme><name>$OB_THEME_NAME</name></theme> in $OB_CFG manually." >&2
    fi
else
    echo "[INFO] No $OB_CFG found yet. Copy /etc/xdg/openbox/rc.xml to $OB_CFG and re-run to activate Openbox theming."
fi

# 5. Safely update ~/.config/lxqt/lxqt.conf (only theme/style/font; Plasma 6 untouched)
if [[ -f "$LXQT_CFG" ]] && command -v python3 >/dev/null 2>&1; then
    backup_file "$LXQT_CFG" "lxqt.conf"
    python3 - "$LXQT_CFG" <<'PY'
import sys, configparser

path = sys.argv[1]
cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(path, encoding="utf-8")
if not cp.has_section("General"):
    cp.add_section("General")
cp.set("General", "theme", "KraneNext")
if not cp.has_section("Qt"):
    cp.add_section("Qt")
cp.set("Qt", "style", "Fusion")
cp.set("Qt", "font", "Noto Sans,10,-1,5,400,0,0,0,0,0")
with open(path, "w", encoding="utf-8") as f:
    cp.write(f, space_around_delimiters=False)
PY
    echo "[OK] Updated LXQt theme settings in $LXQT_CFG"
fi

# 6. Safely update ~/.config/qt6ct/qt6ct.conf when qt6ct is installed (Plasma 6 untouched)
if command -v qt6ct >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    mkdir -p "$(dirname "$QT6CT_CFG")"
    if [[ -f "$QT6CT_CFG" ]]; then
        backup_file "$QT6CT_CFG" "qt6ct.conf"
    fi
    ACTIVE_QSS_PATH="$QT6CT_QSS_DIR/krane-next-active.qss"
    python3 - "$QT6CT_CFG" "$ACTIVE_QSS_PATH" <<'PY'
import sys, configparser

path, qss_path = sys.argv[1], sys.argv[2]
cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(path, encoding="utf-8")
if not cp.has_section("Appearance"):
    cp.add_section("Appearance")
cp.set("Appearance", "style", "Fusion")
cp.set("Appearance", "custom_palette", "false")
if not cp.has_section("Interface"):
    cp.add_section("Interface")
cp.set("Interface", "stylesheets", qss_path)
with open(path, "w", encoding="utf-8") as f:
    cp.write(f, space_around_delimiters=False)
PY
    echo "[OK] Updated qt6ct stylesheet in $QT6CT_CFG"
fi

# 7. Reload Openbox live if running inside X11
if command -v openbox >/dev/null 2>&1 && [[ -n "${DISPLAY:-}" ]]; then
    openbox --reconfigure >/dev/null 2>&1 || true
    echo "[OK] Triggered openbox --reconfigure"
fi

echo "[DONE] Unified Krane Next theme ($MODE) applied without touching KDE Plasma 6."
echo "       To restore previous user configs: apply-krane-theme.sh --rollback"
