#!/usr/bin/env bash
# Krane Next session launcher for LXQt 2 + Openbox on Arch Linux ARM.
# Stops conflicting stock LXQt shell modules so Krane Next owns the panel,
# desktop wallpaper, and freedesktop notifications cleanly.

set -euo pipefail

# Wait briefly for X11 and Openbox to finish mapping the root window.
for _ in $(seq 1 20); do
    if xprop -root _NET_SUPPORTING_WM_CHECK >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done

# Ensure stock LXQt panel/notification daemon/desktop icons do not conflict.
pkill -x lxqt-panel >/dev/null 2>&1 || true
pkill -x lxqt-notificationd >/dev/null 2>&1 || true
pkill -f "pcmanfm-qt --desktop" >/dev/null 2>&1 || true

# Start picom if installed and not already running (optional; shell degrades gracefully).
if command -v picom >/dev/null 2>&1 && ! pgrep -x picom >/dev/null 2>&1; then
    PICOM_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/krane-next/picom.conf"
    if [[ -f "$PICOM_CFG" ]]; then
        picom --config "$PICOM_CFG" -b
    elif [[ -f /usr/share/krane-next/picom.conf ]]; then
        picom --config /usr/share/krane-next/picom.conf -b
    else
        picom -b
    fi
fi

# Favor crisp OpenGL ES / software fallback on ARM boards without breaking desktop GPUs.
export QT_QPA_PLATFORM=xcb
export QT_QUICK_CONTROLS_STYLE=Basic

exec krane-next "$@"
