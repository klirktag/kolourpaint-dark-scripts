# Dark theme for KolourPaint — apt and Flatpak (no root required)

This documents how to run **KolourPaint** with a proper **Breeze Dark** theme —
dark widgets *and* light, legible icons — on a machine where you may not have
`sudo`, and where the desktop is GNOME/Yaru rather than KDE Plasma.

Covers **both** builds:
* the **apt / system** KolourPaint (Qt 5 / KDE Frameworks 5), and
* the **Flatpak** `org.kde.kolourpaint` (Qt 6 / KDE Frameworks 6, on the
  `org.kde.Platform` runtime).

Tested on **Ubuntu 24.04 (Noble)**.

## TL;DR

**apt / system KolourPaint (KF5/Qt5):**
```bash
./setup-kolourpaint-dark.sh     # one-time, no sudo — installs assets into ~/.local + ~/.config
./run-kolourpaint-dark.sh       # launch the dark KolourPaint (args pass through, e.g. an image path)
```

**Flatpak KolourPaint (`org.kde.kolourpaint`, KF6/Qt6):**
```bash
./setup-kolourpaint-dark-flatpak.sh   # one-time, no root — writes sandbox kdeglobals + flatpak override
./run-kolourpaint-dark-flatpak.sh     # (or just `flatpak run org.kde.kolourpaint` — it's dark now too)
```

The two builds need **different** treatment — see "apt vs Flatpak" below.

---

## The problem(s) and how each was solved

### 1. KolourPaint wouldn't even start from this shell

Launched from inside the VS Code **Snap**, the environment leaks Snap variables
(`LD_LIBRARY_PATH` remnants, `GTK_PATH`, `GIO_MODULE_DIR`, `LOCPATH`, …) that
point into `/snap/...`. The system `kolourpaint` then picked up Snap's `core20`
glibc and crashed:

```
kolourpaint: symbol lookup error: /snap/core20/.../libpthread.so.0: undefined symbol: __libc_pthread_init, version GLIBC_PRIVATE
```

**Fix:** launch in a sanitised environment with `env -i`, passing through only
the session essentials (`DISPLAY`, `XAUTHORITY`, `XDG_RUNTIME_DIR`,
`DBUS_SESSION_BUS_ADDRESS`, a clean `PATH`). If you start KolourPaint from a
normal (non-Snap) terminal you don't hit this, but the launcher sanitises
unconditionally so it's safe either way.

### 2. Making it dark — and *why a stylesheet is not enough*

This box has **no** Breeze, **no** KDE colour schemes, and **no** Qt style
plugins installed — only the built-in Fusion style and the GTK3 platform theme.
Two tempting approaches both fall short:

| Attempt | Widgets | Icons | Why it fails |
|---|---|---|---|
| Fusion + a dark Qt **stylesheet** (`-stylesheet dark.qss`) | dark ✅ | **dark on dark** ❌ | A QSS does **not** change the Qt *palette*. |
| `QT_QPA_PLATFORMTHEME=gtk3` + a dark GTK theme | **light** ❌ | dark ❌ | `qgtk3` did not propagate a dark palette here. |

The key insight about the **icons**: Breeze icons are *monochrome SVGs that are
re-coloured at runtime* by KDE's `KIconLoader`, using the **text colour of the
active Qt colour scheme** (i.e. the application's `QPalette`). So:

* Switching the icon *theme* name to `breeze-dark` alone is **not** enough.
* A dark *stylesheet* leaves the palette light → icons get tinted **dark** →
  invisible on a dark background.
* You need a genuinely **dark palette** applied to the app. Then dark icons
  become light automatically, for free.

### 3. The proper fix: the KDE Qt *platform theme*

The component that applies a KDE colour scheme to the Qt palette (outside a
Plasma session) is the **`kde` Qt platform theme**,
`KDEPlasmaPlatformTheme.so`, shipped in the `plasma-integration` package.

We can't `apt install` it without root — but we don't have to. We:

1. `apt-get download` (no root) **`breeze-icon-theme`** and
   **`plasma-integration`**.
2. Extract just the files we need into user-searched paths:
   * `~/.local/share/icons/{breeze,breeze-dark}` — the icon set.
   * `~/.local/lib/<arch>/qt5/plugins/platformthemes/KDEPlasmaPlatformTheme.so`
     — the platform theme. (Its `ldd` came back clean — all dependent libs are
     already present from KolourPaint's own KF5 stack — so the user-local copy
     just works.)
3. Write a **Breeze Dark** colour scheme to
   `~/.config/kolourpaint-dark/kdeglobals`.
4. Launch with:
   ```
   QT_QPA_PLATFORMTHEME=kde
   QT_PLUGIN_PATH=~/.local/lib/<arch>/qt5/plugins
   XDG_CONFIG_HOME=~/.config/kolourpaint-dark      # isolated kdeglobals
   XDG_DATA_HOME / XDG_DATA_DIRS                    # so both icon sets are found
   ```

`KDEPlasmaPlatformTheme` reads the `[Colors:*]` sections from our `kdeglobals`,
applies them to the `QPalette` → **dark widgets**, and `KIconLoader` then tints
the monochrome Breeze icons to the scheme's light text colour → **light icons**.

> Using a dedicated `XDG_CONFIG_HOME` means this dark scheme is **isolated** —
> it does not alter your normal KDE/Qt app settings.

---

## apt vs Flatpak — same idea, different delivery

The **core principle is identical** for both builds: apply a real **dark Qt
palette** via the **`kde` Qt platform theme**, so widgets go dark *and* the
monochrome Breeze icons get tinted light. What differs is where the pieces come
from.

| | apt / system (KF5/Qt5) | Flatpak `org.kde.kolourpaint` (KF6/Qt6) |
|---|---|---|
| Breeze icons | **missing** → download+extract to `~/.local` | **already in** the `org.kde.Platform` runtime |
| `kde` platform theme | **missing** → extract `KDEPlasmaPlatformTheme.so` to `~/.local` | **already in** the runtime (`KDEPlasmaPlatformTheme6.so`) |
| Breeze-Dark colour scheme | hand-supplied `kdeglobals` | runtime ships `BreezeDark.colors`; we copy it into the sandbox `kdeglobals` |
| Where config lives | `~/.config/kolourpaint-dark/` (isolated `XDG_CONFIG_HOME`) | `~/.var/app/org.kde.kolourpaint/config/` (the sandbox's own config) |
| Activation | `QT_QPA_PLATFORMTHEME=kde` + `QT_PLUGIN_PATH` in `env -i` launcher | `QT_QPA_PLATFORMTHEME=kde` via a persistent `flatpak override --user` |
| Env sanitising | yes (`env -i`, to dodge Snap pollution) | not needed (Flatpak controls the sandbox env) |

### Gotcha: a Snap-confined shell hides your Flatpak app

If the Flatpak was **installed from inside a Snap-confined terminal** (e.g. the
Snap build of VS Code), `XDG_DATA_HOME` is redirected into the Snap's private
tree, so `flatpak install --user` puts the app under
`~/snap/<name>/<rev>/.local/share/flatpak` instead of the standard
`~/.local/share/flatpak`. From a normal terminal `flatpak` then says:

```
Flatpak app 'org.kde.kolourpaint' is not installed.
```

The scripts handle this automatically: they search the standard location *and*
any `~/snap/*/*/.local/share/flatpak` dirs and point flatpak at whichever one
actually contains the app via `FLATPAK_USER_DIR`.

The clean long-term fix is to reinstall the app into the standard location from a
non-Snap terminal:

```bash
flatpak install --user flathub org.kde.kolourpaint
```

(Better still: don't run the Snap build of VS Code — install the unconfined
`.deb` from Microsoft's apt repo — so nothing leaks into the integrated
terminal in the first place.)

### Flatpak specifics

Because the KDE runtime already contains everything, the Flatpak setup only:

1. Writes a Breeze-Dark `kdeglobals` (copied from the runtime's authoritative
   `/usr/share/color-schemes/BreezeDark.colors`, plus `[Icons] Theme=breeze-dark`)
   into the app's sandbox config dir `~/.var/app/org.kde.kolourpaint/config/`.
2. Sets a **persistent** env override so *every* launch (run script, app menu,
   `flatpak run`) is themed:
   ```bash
   flatpak override --user --env=QT_QPA_PLATFORMTHEME=kde org.kde.kolourpaint
   ```

Revert the Flatpak theming with:
```bash
flatpak override --user --unset-env=QT_QPA_PLATFORMTHEME org.kde.kolourpaint
rm ~/.var/app/org.kde.kolourpaint/config/kdeglobals
```

## What gets installed (and how to undo it)

Everything is in your home directory — nothing system-wide:

```
~/.local/share/icons/breeze/                                  # Breeze icons (light bg)
~/.local/share/icons/breeze-dark/                             # Breeze icons (dark bg)
~/.local/lib/<arch>/qt5/plugins/platformthemes/KDEPlasmaPlatformTheme.so
~/.config/kolourpaint-dark/kdeglobals                         # Breeze Dark colour scheme
~/.config/kolourpaint-dark/kolourpaintrc                      # created by KolourPaint on first run
```

To remove it all:

```bash
rm -rf ~/.config/kolourpaint-dark
rm -rf ~/.local/share/icons/breeze ~/.local/share/icons/breeze-dark
rm -f  ~/.local/lib/*/qt5/plugins/platformthemes/KDEPlasmaPlatformTheme.so
```

## If you *do* have root

Then skip the user-local extraction entirely:

```bash
sudo apt install breeze-icon-theme plasma-integration
```

`run-kolourpaint-dark.sh` still works as-is (system plugins are found without
`QT_PLUGIN_PATH`); you can delete the `~/.local` copies.

## Requirements on the target machine

* `kolourpaint` installed (`sudo apt install kolourpaint`).
* `apt-get`, `dpkg-deb`, `dpkg-architecture` (all part of a standard Debian/
  Ubuntu base) for the setup script.
* The two packages reachable from your apt sources (the `universe` component on
  Ubuntu).
* An X11 / XWayland session (KolourPaint is an X11 app).

## Files

| File | Purpose |
|---|---|
| `setup-kolourpaint-dark.sh` | **apt** version: one-time, no-root install of the icon set, the KDE platform theme plugin, and the Breeze-Dark colour scheme into your home directory. Idempotent. |
| `run-kolourpaint-dark.sh`   | **apt** version: launch KolourPaint with the dark theme in a sanitised environment. Passes args through to `kolourpaint`. |
| `setup-kolourpaint-dark-flatpak.sh` | **Flatpak** version: one-time, no-root setup — writes the sandbox `kdeglobals` and sets the persistent `flatpak override`. Idempotent. |
| `run-kolourpaint-dark-flatpak.sh`   | **Flatpak** version: `flatpak run` the dark KolourPaint. Passes args through. |
| `KOLOURPAINT-DARK-THEME.md` | This document. |

> Note: `install-dependencies.sh` in this repo is **unrelated** — it sets up the
> Flatpak KF6 toolchain for *building* the `dark-theme` branch from source.
