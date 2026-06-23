#!/usr/bin/env bash
#
# One-time setup for a NATIVE dark theme for the apt-installed KolourPaint,
# WITHOUT root. Everything lands in your user directories (~/.local, ~/.config).
#
#   ./setup-kolourpaint-dark.sh        # then: ./run-kolourpaint-dark.sh
#
# Why this works without sudo:
#   KolourPaint is a KDE Frameworks 5 / Qt5 app. Its monochrome "Breeze" icons
#   are re-coloured at runtime by KIconLoader using the *text colour of the
#   active Qt colour scheme*. So to get LIGHT icons you need a genuinely dark
#   palette applied to the app -- not just a dark stylesheet. The component
#   that applies a KDE colour scheme to the Qt palette is the "kde" Qt platform
#   theme (KDEPlasmaPlatformTheme.so, from the plasma-integration package).
#
#   We don't have root to `apt install`, but we don't need it: we download the
#   two relevant packages with `apt-get download` (no root) and extract just the
#   files we need into ~/.local, where Qt/KDE search automatically:
#       breeze-icon-theme   -> the Breeze / Breeze-dark icon set
#       plasma-integration  -> the "kde" Qt platform theme plugin
#   plus a Breeze-Dark colour scheme written to ~/.config/kolourpaint-dark.
#
# If you DO have root and would rather install system-wide, the equivalent is:
#       sudo apt install breeze-icon-theme plasma-integration
#   and you can then delete the ~/.local copies this script creates.
#
set -euo pipefail

ARCH_TRIPLET="$(dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || echo x86_64-linux-gnu)"
LOCAL_ICONS="$HOME/.local/share/icons"
LOCAL_QT_PLUGINS="$HOME/.local/lib/${ARCH_TRIPLET}/qt5/plugins"
CFG_DIR="$HOME/.config/kolourpaint-dark"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fetch_and_extract() {  # $1 = package name, $2 = dest prefix
    local pkg="$1" dest="$2"
    echo ">> Downloading $pkg (no root)..."
    ( cd "$WORK" && apt-get download "$pkg" )
    echo ">> Extracting $pkg into $dest ..."
    dpkg-deb -x "$WORK"/${pkg}_*.deb "$dest"
}

# --- 1. Breeze icons (provides breeze + breeze-dark) ---
if [[ -d "$LOCAL_ICONS/breeze-dark" ]]; then
    echo ">> breeze-dark icons already present, skipping."
else
    fetch_and_extract breeze-icon-theme "$WORK/breeze"
    mkdir -p "$LOCAL_ICONS"
    cp -r "$WORK/breeze/usr/share/icons/breeze"      "$LOCAL_ICONS/" 2>/dev/null || true
    cp -r "$WORK/breeze/usr/share/icons/breeze-dark" "$LOCAL_ICONS/"
fi

# --- 2. KDE Qt platform theme plugin ---
PLUGIN="$LOCAL_QT_PLUGINS/platformthemes/KDEPlasmaPlatformTheme.so"
if [[ -f "$PLUGIN" ]]; then
    echo ">> KDE platform theme plugin already present, skipping."
else
    fetch_and_extract plasma-integration "$WORK/pi"
    mkdir -p "$LOCAL_QT_PLUGINS/platformthemes"
    cp "$WORK/pi/usr/lib/${ARCH_TRIPLET}/qt5/plugins/platformthemes/KDEPlasmaPlatformTheme.so" \
       "$LOCAL_QT_PLUGINS/platformthemes/"
fi
echo ">> Verifying plugin dependencies are satisfied..."
if ldd "$PLUGIN" 2>/dev/null | grep -q 'not found'; then
    echo "!! WARNING: the KDE platform theme plugin has missing libraries:" >&2
    ldd "$PLUGIN" | grep 'not found' >&2
    echo "!! You may need: sudo apt install plasma-integration" >&2
fi

# --- 3. Breeze-Dark colour scheme (drives the dark palette + light icon tint) ---
mkdir -p "$CFG_DIR"
cat > "$CFG_DIR/kdeglobals" <<'KDEGLOBALS'
[General]
ColorScheme=BreezeDark
Name=Breeze Dark
shadeSortColumn=true

[Icons]
Theme=breeze-dark

[KDE]
contrast=4
widgetStyle=Fusion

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

echo
echo ">> Setup complete. Launch the dark KolourPaint with:"
echo "       ./run-kolourpaint-dark.sh"
