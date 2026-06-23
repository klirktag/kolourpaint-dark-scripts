#!/usr/bin/env bash
#
# Launch the apt-installed KolourPaint with a native KDE Breeze-Dark theme
# (dark widgets + light, legible icons). Run setup-kolourpaint-dark.sh once
# first to install the required assets into ~/.local and ~/.config.
#
# Any arguments are passed through to kolourpaint, e.g.:
#       ./run-kolourpaint-dark.sh image.png
#
set -euo pipefail

ARCH_TRIPLET="$(dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || echo x86_64-linux-gnu)"
CFG_DIR="$HOME/.config/kolourpaint-dark"
QT_PLUGINS="$HOME/.local/lib/${ARCH_TRIPLET}/qt5/plugins"

# --- sanity checks ---
if [[ ! -f "$CFG_DIR/kdeglobals" ]]; then
    echo "Missing $CFG_DIR/kdeglobals -- run ./setup-kolourpaint-dark.sh first." >&2
    exit 1
fi
command -v kolourpaint >/dev/null || { echo "kolourpaint is not installed (sudo apt install kolourpaint)." >&2; exit 1; }

# --- capture the live session's display/bus details BEFORE we sanitise the env ---
# (Needed because we relaunch with `env -i` to strip any polluted variables,
#  e.g. when this is started from inside a Snap-confined terminal.)
DISP="${DISPLAY:-:0}"
RUNDIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
DBUS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=${RUNDIR}/bus}"
XAUTH="${XAUTHORITY:-}"
if [[ -z "$XAUTH" ]]; then
    for cand in "$HOME/.Xauthority" "${RUNDIR}/gdm/Xauthority"; do
        [[ -f "$cand" ]] && { XAUTH="$cand"; break; }
    done
fi

# --- launch in a clean environment with the KDE platform theme ---
#   QT_QPA_PLATFORMTHEME=kde  -> KDEPlasmaPlatformTheme applies the colour scheme
#                               from kdeglobals to the Qt palette (=> dark widgets,
#                               and KIconLoader tints the Breeze icons light).
#   XDG_CONFIG_HOME           -> our isolated kdeglobals (BreezeDark); does not
#                               touch the user's normal KDE settings.
#   QT_PLUGIN_PATH            -> where our user-local "kde" platform theme lives.
exec env -i \
    HOME="$HOME" \
    USER="${USER:-$(id -un)}" \
    LANG="${LANG:-C.UTF-8}" \
    DISPLAY="$DISP" \
    XAUTHORITY="$XAUTH" \
    XDG_RUNTIME_DIR="$RUNDIR" \
    DBUS_SESSION_BUS_ADDRESS="$DBUS" \
    PATH="/usr/bin:/bin" \
    XDG_CONFIG_HOME="$CFG_DIR" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_DATA_DIRS="/usr/share:/usr/local/share:$HOME/.local/share" \
    QT_PLUGIN_PATH="$QT_PLUGINS" \
    QT_QPA_PLATFORMTHEME=kde \
    kolourpaint "$@"
