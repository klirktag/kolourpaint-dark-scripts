#!/usr/bin/env bash
#
# Launch the FLATPAK KolourPaint (org.kde.kolourpaint) with a native KDE
# Breeze-Dark theme (dark widgets + light icons). Run
# setup-kolourpaint-dark-flatpak.sh once first.
#
# Args pass through to kolourpaint, e.g.:
#       ./run-kolourpaint-dark-flatpak.sh image.png
#
set -euo pipefail

APP=org.kde.kolourpaint

# Locate the flatpak user-installation that actually contains the app.
# Gotcha: if the app was installed from inside a Snap-confined shell (e.g. a
# Snap VS Code terminal), XDG_DATA_HOME is redirected and the app ends up under
# the Snap's private flatpak dir (~/snap/<name>/<rev>/.local/share/flatpak)
# rather than the standard ~/.local/share/flatpak. From a normal terminal
# flatpak then reports it "not installed". We find whichever dir really has it
# and point flatpak there via FLATPAK_USER_DIR.
locate_flatpak_userdir() {
    local cands=() d
    [ -n "${FLATPAK_USER_DIR:-}" ] && cands+=("$FLATPAK_USER_DIR")
    cands+=("${XDG_DATA_HOME:-$HOME/.local/share}/flatpak" "$HOME/.local/share/flatpak")
    for d in "$HOME"/snap/*/*/.local/share/flatpak; do cands+=("$d"); done
    for d in "${cands[@]}"; do
        [ -d "$d/app/$APP" ] && { printf '%s\n' "$d"; return 0; }
    done
    return 1
}
FP_DIR="$(locate_flatpak_userdir || true)"
[ -n "$FP_DIR" ] && export FLATPAK_USER_DIR="$FP_DIR"

flatpak info "$APP" >/dev/null 2>&1 || {
    echo "Flatpak app '$APP' is not installed." >&2
    echo "Install it with: flatpak install flathub $APP" >&2
    exit 1
}

# QT_QPA_PLATFORMTHEME=kde activates the KDEPlasmaPlatformTheme already present in
# the org.kde.Platform runtime, which applies the Breeze-Dark colour scheme from
# the sandbox kdeglobals to the Qt palette (=> dark widgets + light-tinted icons).
# (This is also set as a persistent `flatpak override` by the setup script; we
#  pass it explicitly here too so the script works regardless.)
exec flatpak run --env=QT_QPA_PLATFORMTHEME=kde "$APP" "$@"
