# CLAUDE.md

Guidance for working in this directory.

## What this project is

A small set of **shell scripts that give KolourPaint a dark (Breeze Dark)
theme** — dark widgets *and* light, legible icons — on a non-KDE desktop
(GNOME/Yaru, Ubuntu 24.04), **without root**.

It covers two separate KolourPaint builds, which need different handling:

| Build | Toolkit | How it's themed |
|---|---|---|
| **apt / system** `kolourpaint` | Qt 5 / KDE Frameworks 5 | Install Breeze icons + the `kde` Qt platform theme into `~/.local`, supply a Breeze-Dark `kdeglobals`, launch via a sanitised `env -i`. |
| **Flatpak** `org.kde.kolourpaint` | Qt 6 / KF 6 (`org.kde.Platform`) | Runtime already ships everything; just drop a Breeze-Dark `kdeglobals` in the sandbox config + a persistent `flatpak override` for `QT_QPA_PLATFORMTHEME=kde`. |

This is **not** the KolourPaint source tree — it's only the theming scripts and
their docs. (The source checkout lived at `~/wclone/kolourpaint/dark-theme`.)

## Files

| File | Purpose |
|---|---|
| `setup-kolourpaint-dark.sh` | apt version, one-time no-root setup: downloads `breeze-icon-theme` + `plasma-integration` via `apt-get download`, extracts what's needed into `~/.local`, writes `~/.config/kolourpaint-dark/kdeglobals`. Idempotent. |
| `run-kolourpaint-dark.sh` | apt version launcher. Runs `kolourpaint` in a sanitised `env -i` with `QT_QPA_PLATFORMTHEME=kde`. Args pass through. |
| `setup-kolourpaint-dark-flatpak.sh` | Flatpak version, one-time no-root setup: writes the sandbox `kdeglobals` and sets the persistent `flatpak override`. Idempotent. |
| `run-kolourpaint-dark-flatpak.sh` | Flatpak version launcher: `flatpak run --env=QT_QPA_PLATFORMTHEME=kde org.kde.kolourpaint`. Args pass through. |
| `KOLOURPAINT-DARK-THEME.md` | Full write-up: every problem, why the obvious fixes fail, and the proper solution. Read this for the deep detail. |
| `install-dependencies.sh` | **Unrelated to theming.** Installs the Flatpak **KF6 build toolchain** (KDE Platform/SDK 6.10) used to *compile* the KolourPaint `dark-theme` branch from source. Kept here for convenience. |

## Usage

```bash
# apt / system KolourPaint
./setup-kolourpaint-dark.sh        # once
./run-kolourpaint-dark.sh          # launch (optionally pass an image path)

# Flatpak KolourPaint
./setup-kolourpaint-dark-flatpak.sh    # once
./run-kolourpaint-dark-flatpak.sh      # (or just: flatpak run org.kde.kolourpaint)
```

## The core technical insight (don't lose this)

Breeze icons are **monochrome SVGs re-coloured at runtime** by KDE's
`KIconLoader`, using the **text colour of the app's Qt `QPalette`**. Therefore:

- A dark **stylesheet** (QSS) darkens widgets but does **not** change the
  palette → icons get tinted dark → invisible on a dark background. ❌
- Renaming the icon theme to `breeze-dark` alone is **not** enough. ❌
- You must apply a genuinely **dark palette** to the app. The thing that does
  that (outside a Plasma session) is the **`kde` Qt platform theme**
  (`KDEPlasmaPlatformTheme*.so`, from `plasma-integration`). Once it applies a
  Breeze-Dark colour scheme, widgets go dark **and** icons become light
  automatically. ✅

## Environment gotchas on this machine (important)

This box runs a **Snap build of VS Code**; commands launched from its integrated
terminal inherit Snap pollution. Watch for:

1. **Snap env breaks system GUI apps.** `LD`/`GTK_PATH`/`LOCPATH`/`GIO_MODULE_DIR`
   etc. point into `/snap/...`, so the system `kolourpaint` picks up Snap's
   `core20` glibc and crashes (`__libc_pthread_init` symbol error). Fix: launch
   with `env -i` passing only `DISPLAY`, `XAUTHORITY`, `XDG_RUNTIME_DIR`,
   `DBUS_SESSION_BUS_ADDRESS`, a clean `PATH` (this is what `run-...-dark.sh`
   does).
2. **`pkill -f kolourpaint` kills your own shell** — the Bash command line
   contains the word "kolourpaint", so `-f` matches it. Use `killall kolourpaint`
   or `pkill -x kolourpaint`.
3. **Snap-trapped Flatpak installs.** `XDG_DATA_HOME` is redirected under Snap,
   so `flatpak install --user` may put apps under
   `~/snap/<name>/<rev>/.local/share/flatpak` instead of `~/.local/share/flatpak`.
   From a clean terminal `flatpak` then says "not installed". The flatpak scripts
   auto-detect this and set `FLATPAK_USER_DIR` to the dir that actually has the
   app.
4. **Backgrounded GUI processes get reaped** when a Bash tool call returns, so an
   app won't persist across calls. To screenshot during development: launch +
   `sleep` + `import -window <id>` (ImageMagick) all in ONE command. Get the
   window id with `wmctrl -l | grep 'KolourPaint$'`.

The clean long-term fix for #1–#3 is to replace the Snap VS Code with the
unconfined `.deb` from Microsoft's apt repo. (Before removing the Snap, rescue
any Flatpak apps trapped under `~/snap/code/.../flatpak` — e.g. reinstall them
with `flatpak install --user flathub <id>` — or they'll be deleted with it.)

## Conventions

- Prefer `master` over `main` if this becomes a git repo.
- Keep parallel build/test `-j` flags at `$(nproc) - 1`.
- Scripts must stay **no-root** and **idempotent**; all state goes in the user's
  home (`~/.local`, `~/.config`, `~/.var/app/...`). Document any new env gotcha
  here.
