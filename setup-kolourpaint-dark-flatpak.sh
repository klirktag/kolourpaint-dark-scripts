#!/usr/bin/env bash
#
# One-time setup for a NATIVE dark theme for the FLATPAK KolourPaint
# (org.kde.kolourpaint). No root required. Flatpak per-user only.
#
#   ./setup-kolourpaint-dark-flatpak.sh      # then: ./run-kolourpaint-dark-flatpak.sh
#
# Why this is simpler than the apt version:
#   The Flatpak runs on the org.kde.Platform (KDE Frameworks 6 / Qt 6) runtime,
#   which ALREADY ships everything needed for theming:
#       * the Breeze / Breeze-dark icon sets,
#       * the Breeze colour schemes (incl. BreezeDark.colors),
#       * the "kde" Qt platform theme (KDEPlasmaPlatformTheme6.so).
#   We don't need to install anything. We only have to:
#     1. give the app a kdeglobals that selects Breeze Dark, in its sandbox
#        config dir (~/.var/app/<id>/config), and
#     2. tell Qt to use the KDE platform theme so that scheme is applied to the
#        palette (which also makes KIconLoader tint the monochrome icons light).
#
# See KOLOURPAINT-DARK-THEME.md for the full "why monochrome icons need a dark
# palette, not just a dark stylesheet" explanation -- it applies here too.
#
set -euo pipefail

APP=org.kde.kolourpaint
CFG="$HOME/.var/app/$APP/config"

# Locate the flatpak user-installation that actually contains the app -- it may
# live under a Snap-private dir if it was installed from a Snap-confined shell.
# (See the matching note in run-kolourpaint-dark-flatpak.sh.)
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

mkdir -p "$CFG"

# --- 1. kdeglobals = Breeze Dark colour scheme + breeze-dark icons ---
# Prefer the runtime's authoritative BreezeDark.colors (version-matched); fall
# back to an embedded copy if reading from the sandbox fails for any reason.
echo ">> Writing Breeze-Dark colour scheme to $CFG/kdeglobals ..."
if flatpak run --command=cat "$APP" /usr/share/color-schemes/BreezeDark.colors \
       > "$CFG/kdeglobals.tmp" 2>/dev/null && [[ -s "$CFG/kdeglobals.tmp" ]]; then
    mv "$CFG/kdeglobals.tmp" "$CFG/kdeglobals"
else
    rm -f "$CFG/kdeglobals.tmp"
    echo ">> (using embedded fallback colour scheme)"
    cat > "$CFG/kdeglobals" <<'KDEGLOBALS'
[General]
ColorScheme=BreezeDark
Name=Breeze Dark

[KDE]
widgetStyle=Breeze

[Colors:Window]
BackgroundNormal=42,46,50
BackgroundAlternate=49,54,59
ForegroundNormal=239,240,241
ForegroundInactive=161,169,177
ForegroundActive=61,174,233
ForegroundLink=29,153,243
ForegroundVisited=155,89,182
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundPositive=39,174,96
DecorationFocus=61,174,233
DecorationHover=61,174,233

[Colors:View]
BackgroundNormal=27,30,32
BackgroundAlternate=35,38,41
ForegroundNormal=239,240,241
ForegroundInactive=161,169,177
ForegroundActive=61,174,233
ForegroundLink=29,153,243
ForegroundVisited=155,89,182
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundPositive=39,174,96
DecorationFocus=61,174,233
DecorationHover=61,174,233

[Colors:Button]
BackgroundNormal=49,54,59
BackgroundAlternate=42,46,50
ForegroundNormal=239,240,241
ForegroundInactive=161,169,177
ForegroundActive=61,174,233
ForegroundLink=29,153,243
ForegroundVisited=155,89,182
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundPositive=39,174,96
DecorationFocus=61,174,233
DecorationHover=61,174,233

[Colors:Selection]
BackgroundNormal=61,174,233
BackgroundAlternate=30,87,116
ForegroundNormal=239,240,241
ForegroundInactive=239,240,241
ForegroundActive=252,252,252
ForegroundLink=253,188,75
ForegroundVisited=155,89,182
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundPositive=39,174,96
DecorationFocus=61,174,233
DecorationHover=61,174,233

[Colors:Tooltip]
BackgroundNormal=42,46,50
BackgroundAlternate=49,54,59
ForegroundNormal=239,240,241
ForegroundInactive=161,169,177
ForegroundActive=61,174,233
ForegroundLink=29,153,243
ForegroundVisited=155,89,182
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundPositive=39,174,96
DecorationFocus=61,174,233
DecorationHover=61,174,233

[Colors:Complementary]
BackgroundNormal=42,46,50
BackgroundAlternate=49,54,59
ForegroundNormal=239,240,241
ForegroundInactive=161,169,177
ForegroundActive=61,174,233
ForegroundLink=29,153,243
ForegroundVisited=155,89,182
ForegroundNegative=218,68,83
ForegroundNeutral=246,116,0
ForegroundPositive=39,174,96
DecorationFocus=61,174,233
DecorationHover=61,174,233
KDEGLOBALS
fi

# Select the dark icon variant (idempotent: regenerated above each run).
printf '\n[Icons]\nTheme=breeze-dark\n' >> "$CFG/kdeglobals"

# --- 2. persist the platform theme env so EVERY launch is dark ---
# (menu/desktop launches included, not just the run script)
echo ">> Setting persistent flatpak override (QT_QPA_PLATFORMTHEME=kde) ..."
flatpak override --user --env=QT_QPA_PLATFORMTHEME=kde "$APP"

echo
echo ">> Done. Launch with either:"
echo "       ./run-kolourpaint-dark-flatpak.sh"
echo "       flatpak run $APP        # also dark now, thanks to the override"
echo
echo "   To revert:  flatpak override --user --unset-env=QT_QPA_PLATFORMTHEME $APP"
echo "               rm $CFG/kdeglobals"
