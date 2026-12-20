#!/usr/bin/env bash
# Standalone X11 session entrypoint for SDDM / LightDM ("Krane Next (Openbox)").
# Completely isolated from KDE Plasma 6: never reads or modifies ~/.config/plasma*.

set -euo pipefail

export XDG_CURRENT_DESKTOP="LXQt:Openbox"
export XDG_SESSION_DESKTOP="krane-next"
export DESKTOP_SESSION="krane-next"
export QT_QPA_PLATFORM="xcb"
export QSG_RENDER_LOOP="basic"
export QT_QUICK_CONTROLS_STYLE="Basic"
export QT_STYLE_OVERRIDE="Fusion"
export XCURSOR_SIZE="${XCURSOR_SIZE:-24}"

# Apply unified Krane Next Qt stylesheet to external Qt/LXQt apps ONLY inside this session.
# Plasma 6 is completely untouched because this script runs only for "Krane Next (Openbox)".
if command -v qt6ct >/dev/null 2>&1 && [[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qt6ct.conf" ]]; then
    export QT_QPA_PLATFORMTHEME="qt6ct"
fi

# Ensure a user D-Bus session exists when started via startx or minimal DM.
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]] && command -v dbus-run-session >/dev/null 2>&1; then
    exec dbus-run-session -- "$0" "$@"
fi

# Prefer user Openbox config if present; otherwise create nothing and use system default.
if ! command -v openbox >/dev/null 2>&1; then
    echo "Krane Next: 'openbox' is required for the standalone session." >&2
    exit 1
fi

openbox &
WM_PID=$!

cleanup() {
    if kill -0 "$WM_PID" >/dev/null 2>&1; then
        kill "$WM_PID" >/dev/null 2>&1 || true
    fi
}
trap cleanup EXIT INT TERM

# Start optional polkit agent for NetworkManager/logind dialogs.
if command -v lxqt-policykit-agent >/dev/null 2>&1 && ! pgrep -x lxqt-policykit-agent >/dev/null 2>&1; then
    lxqt-policykit-agent &
fi

# Start optional picom compositor.
if command -v picom >/dev/null 2>&1 && ! pgrep -x picom >/dev/null 2>&1; then
    PICOM_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/krane-next/picom.conf"
    if [[ -f "$PICOM_CFG" ]]; then
        picom --config "$PICOM_CFG" -b || true
    elif [[ -f /usr/share/krane-next/picom.conf ]]; then
        picom --config /usr/share/krane-next/picom.conf -b || true
    fi
fi

# Wait briefly for Openbox EWMH registration.
if command -v xprop >/dev/null 2>&1; then
    for _ in $(seq 1 30); do
        if xprop -root _NET_SUPPORTING_WM_CHECK >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
fi

# Run Krane Next in the foreground; exiting the shell logs out the session cleanly.
/usr/bin/krane-next "$@"
