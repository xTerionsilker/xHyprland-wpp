# xHyprland-wpp — wallswitcher

Native Hyprland plugin for switching wallpapers from a single folder on all monitors.

- `wallswitcher:next / prev / random` — cycle through the folder (wrap-around, survives restart)
- `wallswitcher:set <path | filename | relative-path | index>` — set a specific wallpaper
- `wallswitcher:menu` — full-screen animated carousel with live previews
- `wallswitcher:current` — show the current wallpaper in a notification
- `wallswitcher:info` — count, backend, and current position (`3/12: name.jpg`)
- Backend `auto`: uses `swww` when its daemon is running, otherwise `hyprpaper`

Works with classic `hyprland.conf` and with the Lua config (`hl.plugin.wallswitcher.*`).

## Contents

- [Requirements](#requirements)
- [Installation](#installation)
- [Configuration](#configuration)
- [Usage](#usage)
- [Menu](#menu)
- [How it works](#how-it-works)
- [Troubleshooting](#troubleshooting)
- [Limitations](#limitations)
- [Changelog](#changelog)
- [Project layout](#project-layout)
- [Development and verification](#development-and-verification)

## Requirements

- Hyprland with plugin headers (`/usr/include/hyprland`), same compiler as Hyprland itself
- Build tools: `make`, `g++` (C++23), `pkg-config` (optional, used by the `Makefile` when available)
- Exactly one wallpaper backend autostarted: `swww-daemon` **or** `hyprpaper`
- For the menu, in order of preference:
  - Qt6 QML runner `qml6` + `util-linux` `script(1)` (pty wrapper) → animated carousel
  - `wofi` → image grid fallback
  - `rofi` → image grid fallback
- Optional: `libnotify` (`notify-send`) for standalone menu errors

Arch example:

```bash
sudo pacman -S hyprland hyprpaper wofi
# or: sudo pacman -S rofi
# swww backend: sudo pacman -S swww
# carousel: sudo pacman -S qt6-declarative util-linux
```

## Installation

### 1. Build the plugin

The plugin must be built against your exact Hyprland version. Rebuild after every Hyprland update.

```bash
make
mkdir -p ~/.config/hypr/plugins
cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

Live-rebuild workflow — unload **before** touching the `.so`, otherwise the compositor crashes:

```bash
hyprctl plugin unload ~/.config/hypr/plugins/wallswitcher.so
make
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

Never overwrite or reload `wallswitcher.so` while it is loaded.

### 2. Via `hyprpm` (alternative to manual build)

```bash
hyprpm add https://github.com/<you>/xHyprland-wpp
hyprpm enable wallswitcher
```

See `hyprpm.toml` for the build definition (`make all` → `wallswitcher.so`).

### 3. Menu files (required for `wallswitcher:menu`)

Without them `wallswitcher:menu` reports an error notification. Install paths:

| Repo file | Install path |
|---|---|
| `scripts/wallmenu.sh` | `~/.config/hypr/scripts/wallmenu.sh` (executable) |
| `carousel/carousel.qml` | `~/.config/hypr/scripts/carousel.qml` |
| `styles/wofi-wall.css` | `~/.config/hypr/scripts/wofi-wall.css` |
| alias | `~/.local/bin/xhyprland-wpp-menu` → `wallmenu.sh` |

```bash
mkdir -p ~/.config/hypr/scripts ~/.local/bin
cp scripts/wallmenu.sh carousel/carousel.qml styles/wofi-wall.css ~/.config/hypr/scripts/
chmod +x ~/.config/hypr/scripts/wallmenu.sh
ln -sf ~/.config/hypr/scripts/wallmenu.sh ~/.local/bin/xhyprland-wpp-menu
```

The plugin resolves the menu command in this order: `~/.config/hypr/scripts/wallmenu.sh`, `xhyprland-wpp-menu` in `PATH`, `wallmenu.sh` in `PATH`. A custom command can be forced via `menu_command` (see below).

## Configuration

Full example: `examples/hyprland.conf.example`.

### Classic config (`hyprland.conf`)

```ini
# Backend: exactly one of these
exec-once = swww-daemon
# exec-once = hyprpaper

plugin:wallswitcher:folder = ~/Pictures/Wallpapers
plugin:wallswitcher:backend = auto
plugin:wallswitcher:fit_mode = cover
plugin:wallswitcher:transition_type = grow
plugin:wallswitcher:transition_duration = 2.0
plugin:wallswitcher:transition_fps = 60
plugin:wallswitcher:recursive = false
plugin:wallswitcher:notify = true
plugin:wallswitcher:menu_command = auto

bind = SUPER SHIFT, W, wallswitcher:menu
```

### Lua config (`hyprland.lua`)

Lua cannot see V2 dispatchers, so the plugin duplicates every dispatcher as a Lua function. Load the plugin **at the very top**, before any `hl.config` block that references its keys:

```lua
hl.plugin.load("~/.config/hypr/plugins/wallswitcher.so")

hl.config({
  ["plugin:wallswitcher:folder"] = "~/Pictures/Wallpapers",
  ["plugin:wallswitcher:backend"] = "auto",
  -- ... same keys as above
})

hl.bind("SUPER SHIFT", "W", function() hl.plugin.wallswitcher.menu() end)
```

### Options reference

| Key | Default | Description |
|---|---|---|
| `plugin:wallswitcher:folder` | `~/Pictures/Wallpapers` | Wallpaper folder (`~` is expanded). One folder for all monitors. |
| `plugin:wallswitcher:backend` | `auto` | `auto` \| `swww` \| `hyprpaper`. `auto` = `swww` if `swww query` succeeds, else `hyprpaper`. |
| `plugin:wallswitcher:fit_mode` | `cover` | hyprpaper fit: `cover` \| `contain` \| `tile` \| `fill`. |
| `plugin:wallswitcher:transition_type` | `grow` | swww `--transition-type` (e.g. `simple`, `fade`, `wipe`, `grow`, `random`, …). |
| `plugin:wallswitcher:transition_duration` | `2.0` | swww `--transition-duration`, seconds. |
| `plugin:wallswitcher:transition_fps` | `60` | swww `--transition-fps`. |
| `plugin:wallswitcher:recursive` | `false` | Scan subfolders when `true`. The menu script itself stays non-recursive (`maxdepth 1`). |
| `plugin:wallswitcher:notify` | `true` | Hyprland notifications for switches and the current wallpaper. Errors always notify. |
| `plugin:wallswitcher:menu_command` | `auto` | `auto` (search order above) or a custom shell command for `wallswitcher:menu`. |

Menu environment overrides (`wallmenu.sh` only):

| Variable | Default | Description |
|---|---|---|
| `WALL_DIR` | `~/Pictures/Wallpapers` | Folder to browse. The plugin always passes its configured `folder`. |
| `WALL_CURRENT` | state file / live query | Current wallpaper. The plugin passes it; standalone runs fall back to `current.txt`, then `hyprpaper listactive` / `swww query`. The menu opens centered on it. |
| `WALL_COLS` | `3` | Column count for the wofi/rofi fallback grid. |
| `WALL_IMG_SIZE` | `192` | Preview size in px for wofi (`--define=image_size=`). |

## Usage

### Dispatchers (classic config / `hyprctl`)

| Dispatcher | Arguments |
|---|---|
| `wallswitcher:next` | — |
| `wallswitcher:prev` | — |
| `wallswitcher:random` | — (never repeats the current wallpaper when more than one exists) |
| `wallswitcher:set` | absolute path, `filename.ext`, path relative to `folder`, or numeric index (`0..n-1` in sorted order) |
| `wallswitcher:menu` | — (launches `wallmenu.sh` detached with `WALL_DIR` from config) |
| `wallswitcher:current` | — (notification with the path from the state file) |
| `wallswitcher:info` | — (notification: count, backend, current `i/n: name`) |

```bash
hyprctl dispatch wallswitcher:next
hyprctl dispatch wallswitcher:prev
hyprctl dispatch wallswitcher:random
hyprctl dispatch wallswitcher:set "/home/user/Pictures/Wallpapers/night.jpg"
hyprctl dispatch wallswitcher:set "night.jpg"
hyprctl dispatch wallswitcher:set 3
hyprctl dispatch wallswitcher:menu
hyprctl dispatch wallswitcher:current
hyprctl dispatch wallswitcher:info
```

### Lua functions (Lua config / `hyprctl eval`)

```lua
hl.plugin.wallswitcher.next()
hl.plugin.wallswitcher.prev()
hl.plugin.wallswitcher.random()
hl.plugin.wallswitcher.set("/home/user/Pictures/Wallpapers/night.jpg")
hl.plugin.wallswitcher.menu()
hl.plugin.wallswitcher.current()
hl.plugin.wallswitcher.info()
```

From the shell under a Lua config, `hyprctl dispatch wallswitcher:...` does not resolve (it routes through Lua eval). Use:

```bash
hyprctl eval 'hl.plugin.wallswitcher.next()'
hyprctl eval 'hl.plugin.wallswitcher.set("/home/user/Pictures/Wallpapers/night.jpg")'
```

`wallmenu.sh` already does this: it tries `hyprctl eval 'hl.plugin.wallswitcher.set("...")'` first and falls back to `hyprctl dispatch wallswitcher:set`.

## Menu

`wallmenu.sh` is the single unified menu. It scans `WALL_DIR` for images, sorts by name, then picks the first available frontend:

1. **QML carousel** (`carousel.qml`, needs `qml6` + `script`). Full-screen `PathView` strip over a **live blurred backdrop that follows the highlighted card with a crossfade + slow settle zoom**, opening **centered on the current wallpaper**: neighbors shrink, tilt in 3D and slide under the centered card (180 ms highlight animation). Centered card gets a glow halo, drop shadow and bright frame; below it a glass pill shows the filename, on top a `i / n` counter with a progress bar.
   - `←/→` — browse, click — highlight, double-click / `Enter` — apply, `Esc` / click outside — cancel
   - `R` or the round on-screen button — roulette: spin-up, 3 full laps, slowdown on a random card **without applying** (`Enter` still required); the button pulses while spinning
   - Data is passed via `carousel-data.js` (`var files = [...]`, plus `var current = "..."` for the **initial** backdrop **and the initial index**), rewritten on every launch next to the QML file
   - Selection is printed as `SELECT:<path>`; because `qml6` swallows `console.log` on a pipe, the script runs it under a pty (`script -qec …`) and parses `qml: SELECT:/…` lines
2. **wofi grid** — textless cards (`img:<path>:text:` + `wofi-wall.css`), stable order via `--cache-file /dev/null`, current wallpaper first so the grid opens highlighted on it
3. **rofi grid** — icon-only rows (`\0icon\x1f<path>`, `-format i` returns the index), pre-selected on the current wallpaper via `-selected-row`

The menu works standalone without the plugin (falls back to `hyprctl dispatch wallswitcher:set` → plain apply path still needs the plugin for that command; without it, only the picker UI runs).

## How it works

- Scan: `jpg/jpeg/png/webp/bmp/gif/tiff/tif/jxl/avif`, sorted by full path. Plugin honors `recursive`; menu script scans one level.
- State: current path in `$XDG_CACHE_HOME/xHyprland-wpp/current.txt` (fallback `~/.cache/xHyprland-wpp/current.txt`). `next`/`prev` compute the index from this file, so wrap-around survives restarts. Basename fallback matches if the folder moved.
- `swww` backend: `swww img '<file>' --transition-type … --transition-duration … --transition-fps …`.
- `hyprpaper` backend: new syntax `hyprctl hyprpaper wallpaper ',<file>,<fit>'`, with fallbacks to legacy `reload ',<file>'` / `wallpaper ',<file>'` for older versions.
- All external commands run on a detached thread; the compositor never blocks.
- `menu` resolves `menu_command`, exports `WALL_DIR` from the configured folder, and launches it detached via `nohup … &`.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `Version mismatch (headers != running hyprland)` on load | Rebuild the `.so` against the running Hyprland with the same compiler (`hyprctl plugin unload …` → `make` → `hyprctl plugin load …`). |
| `hyprctl dispatch wallswitcher:…` fails under Lua config | Expected: Lua configs cannot route V2 dispatchers. Use `hyprctl eval 'hl.plugin.wallswitcher.next()'` etc. |
| `wallswitcher:menu` → "menu script not found" | Install the three menu files to `~/.config/hypr/scripts/` (see above) or set `menu_command` to an explicit path. |
| Carousel opens but selection never applies | Check `qml6` exists and `script(1)` is installed; run `~/.config/hypr/scripts/wallmenu.sh` from a terminal to see `Could not parse selection` errors. `qml` (without `6`) is Qt5 5.15 — the QML uses unversioned imports and must run with `qml6`. |
| Empty folder / "folder empty or not found" | Check `plugin:wallswitcher:folder` (`~` expansion is handled) and file extensions. |
| Wrong backend picked | `auto` probes `swww query`. Force `backend = swww` or `hyprpaper`, and autostart exactly one daemon. |

Live checks: `hyprctl plugin list`, `hyprctl hyprpaper listactive`, `hyprctl configerrors`, `cat ~/.cache/xHyprland-wpp/current.txt`.

## Limitations

- One folder (optionally recursive in the plugin) applied to all monitors. Per-monitor wallpapers are not supported.
- Native `.so` plugin: must be rebuilt for each Hyprland version with matching headers/compiler — no "install and forget".
- Menu fallbacks (wofi/rofi) are preview grids without filenames, roulette, or animations.

## Changelog

- **1.4.2** — backdrop truly keeps up while flipping: neighbors are preloaded into the shared image cache the moment the highlight moves (skipped during roulette cruise), and the backdrop decodes at 480 px wide — invisible under the heavy blur, ~10x cheaper to decode, upload and blur.
- **1.4.1** — fixed the live backdrop trailing one step behind while flipping: load-then-fade (the layer flips only after the image reports `Ready`, stale loads are ignored, stepping back to an already-loaded layer flips instantly). New `--smoke-preview-seq i,j,k` offscreen check.
- **1.4.0** — live backdrop follows the highlighted card: double-buffered crossfade (450 ms) with a slow settle zoom, debounced 80 ms so fast browsing and roulette stay smooth. New `--smoke-preview N` offscreen check (`PREVIEW visible=<path> expected=<path>`).
- **1.3.0** — the menu opens centered on the current wallpaper: carousel starts on its card (exact match, basename fallback), wofi lists it first, rofi pre-selects it via `-selected-row`. New `WALL_CURRENT` env (the plugin passes it); standalone runs fall back to `current.txt`, then a live `hyprpaper listactive` / `swww query` probe.
- **1.2.0** — glass carousel over the live blurred backdrop (counter with progress bar, caption pill, glow halo, roulette button); `src/` split into single-responsibility modules.
- **1.1.0** — crash hardening: no exception ever escapes into the compositor, graceful init on Hyprland version mismatch, config null guards, unload gating, self-owned detached threads, cached backend probe; new `wallswitcher:info` dispatcher.

## Project layout

```
src/main.cpp          — plugin entry: PLUGIN_INIT / PLUGIN_EXIT only
src/globals.hpp/.cpp  — shared state: PHANDLE, G_EXITING, config handles
src/util.hpp/.cpp     — strings/paths: expandUser, shellQuote, trim, toLower, isImage, baseName
src/config.hpp/.cpp   — config accessors: cfgFolder, validatedFit
src/wallpapers.hpp/.cpp — folder scan: listWallpapers, indexOf
src/state.hpp/.cpp    — current.txt: stateFile, loadCurrent, saveCurrent
src/exec.hpp/.cpp     — compositor-safe side effects: notify, runDetached
src/backend.hpp/.cpp  — swww/hyprpaper: swwwAlive, effectiveBackend, applyWallpaper
src/dispatchers.hpp/.cpp — wallswitcher:* dispatchers + guardDispatch + menu resolve
src/lua_api.hpp/.cpp  — hl.plugin.wallswitcher.* Lua duplicates
src/version.hpp       — plugin version (WALLSWITCHER_VERSION)
scripts/wallmenu.sh       — unified menu: QML carousel → wofi grid → rofi grid
carousel/carousel.qml     — animated PathView carousel (QtQuick, run with qml6)
carousel/carousel-data.js — generated wallpaper list (var files = [...]), rewritten on open
styles/wofi-wall.css      — card theme for the wofi fallback only
examples/hyprland.conf.example — annotated config (classic syntax)
Makefile                  — make → wallswitcher.so (shared, PIC, C++23)
hyprpm.toml               — hyprpm metadata (build = ["make all"])
```

## Development and verification

No display needed for the basics:

```bash
bash -n scripts/wallmenu.sh
qmllint carousel/carousel.qml
```

Offscreen carousel smoke test (needs a `carousel-data.js` with real image files next to the QML; wrap in `script -qec …` — same pty trick as the wrapper, otherwise `console.log` is suppressed):

```bash
QT_QPA_PLATFORM=offscreen timeout 20 script -qec "qml6 carousel/carousel.qml -- --smoke" /dev/null
QT_QPA_PLATFORM=offscreen timeout 20 script -qec "qml6 carousel/carousel.qml -- --smoke-select 0" /dev/null  # prints SELECT:<path>
QT_QPA_PLATFORM=offscreen timeout 20 script -qec "qml6 carousel/carousel.qml -- --smoke-preview 2" /dev/null # prints PREVIEW visible=<path> expected=<path> (backdrop follows highlight)
QT_QPA_PLATFORM=offscreen timeout 30 script -qec "qml6 carousel/carousel.qml -- --smoke-preview-seq 1,2,0" /dev/null # prints PREVIEWSEQ per step while flipping
QT_QPA_PLATFORM=offscreen timeout 20 script -qec "qml6 carousel/carousel.qml -- --smoke-roulette" /dev/null # prints ROULETTE landed=<i> steps=<n>, never SELECT
```

Visual check (renders the real thing on the running compositor, auto-quits after the entrance):

```bash
timeout 25 script -qec "qml6 carousel/carousel.qml -- --shot /tmp/shot.png" /dev/null  # needs carousel-data.js with real files
```
