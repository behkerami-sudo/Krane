#!/usr/bin/env bash
# Krane Next autostart launcher for LXQt 2 + Openbox on Arch Linux ARM.
# Refuses to stop conflicting shell processes if a KDE Plasma session is active
# unless --force is explicitly passed, protecting Plasma 6 during side-by-side testing.

set -euo pipefail

FORCE=0
APP_ARGS=()
for arg in "$@"; do
    if [[ "$arg" == "--force" ]]; then
        FORCE=1
    else
        APP_ARGS+=("$arg")
    fi
done

# Detect active KDE Plasma session to avoid touching or disrupting Plasma 6.
CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-}"
if [[ "$FORCE" -eq 0 && "${CURRENT_DESKTOP^^}" == *"KDE"* ]]; then
    echo "Krane Next: KDE Plasma session detected (XDG_CURRENT_DESKTOP=$CURRENT_DESKTOP)." >&2
    echo "Refusing to stop desktop services automatically. Use Xephyr, the Krane Next XSession, or pass --force." >&2
    exit 1
fi

# Wait briefly for X11 window manager to map _NET_SUPPORTING_WM_CHECK.
if command -v xprop >/dev/null 2>&1; then
    for _ in $(seq 1 25); do
        if xprop -root _NET_SUPPORTING_WM_CHECK >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
fi

# Stop conflicting stock LXQt shell modules only in non-Plasma sessions.
if [[ "${CURRENT_DESKTOP^^}" != *"KDE"* ]]; then
    pkill -x lxqt-panel >/dev/null 2>&1 || true
    pkill -x lxqt-notificationd >/dev/null 2>&1 || true
    pkill -f "pcmanfm-qt --desktop" >/dev/null 2>&1 || true
fi

# Start optional picom compositor with MT8183/Panfrost-tuned config (falls back safely to xrender).
if command -v picom >/dev/null 2>&1 && ! pgrep -x picom >/dev/null 2>&1; then
    PICOM_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/krane-next/picom.conf"
    if [[ ! -f "$PICOM_CFG" && -f /usr/share/krane-next/picom.conf ]]; then
        PICOM_CFG="/usr/share/krane-next/picom.conf"
    fi
    if [[ -f "$PICOM_CFG" ]]; then
        picom --config "$PICOM_CFG" -b >/dev/null 2>&1 \
            || picom --config "$PICOM_CFG" --backend xrender --xrender-sync-fence -b >/dev/null 2>&1 \
            || true
    else
        picom --backend glx --vsync --use-damage --no-fading-openclose -b >/dev/null 2>&1 \
            || picom --backend xrender --vsync --use-damage --xrender-sync-fence -b >/dev/null 2>&1 \
            || true
    fi
fi

# Favor stable X11 rendering and low memory overhead on MediaTek MT8183 / Mali-G72.
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QSG_RENDER_LOOP="${QSG_RENDER_LOOP:-basic}"
export QT_QUICK_CONTROLS_STYLE="${QT_QUICK_CONTROLS_STYLE:-Basic}"

exec /usr/bin/krane-next "${APP_ARGS[@]}"
