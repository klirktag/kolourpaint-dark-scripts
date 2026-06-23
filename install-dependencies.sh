#!/usr/bin/env bash
#
# Dependency setup for building KolourPaint (dark-theme branch).
#
# Why Flatpak instead of apt:
#   This branch requires Qt >= 6.6 and KDE Frameworks >= 6.5.
#   Ubuntu 24.04 (Noble) only ships Qt 6.4 and KDE Frameworks 5 in its
#   repositories -- there are no KF6 packages available via apt. The KDE
#   Flatpak SDK provides a complete, matching Qt6 + KF6 toolchain, and the
#   repo already includes a .flatpak-manifest.json that builds against it.
#
# This script only installs the Flatpak runtime + SDK. The actual compile
# (flatpak-builder) is run afterwards and does NOT need this script.
#
# flatpak and flatpak-builder are assumed already installed (they are).
# If not, run: sudo apt install -y flatpak flatpak-builder
#
set -euo pipefail

KDE_RUNTIME_VERSION="6.10"

echo ">> Adding Flathub remote (user scope)..."
flatpak remote-add --user --if-not-exists flathub \
    https://flathub.org/repo/flathub.flatpakrepo

echo ">> Installing KDE Platform + SDK ${KDE_RUNTIME_VERSION} (this is a large download)..."
# Use the explicit --user flathub remote ref to avoid the "flathub exists in
# multiple installations (system/user)" prompt that aborts non-interactively.
# Both Platform (runtime) AND Sdk are required -- flatpak-builder needs the Sdk.
flatpak install --user -y flathub \
    "runtime/org.kde.Platform/x86_64/${KDE_RUNTIME_VERSION}" \
    "runtime/org.kde.Sdk/x86_64/${KDE_RUNTIME_VERSION}"

echo ">> Done. KDE ${KDE_RUNTIME_VERSION} runtime + SDK installed."
