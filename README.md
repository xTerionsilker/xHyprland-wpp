# xHyprland-wpp — wallswitcher

C++ plugin for Hyprland: easy wallpaper switching from a single folder on all monitors.

- `wallswitcher:next / prev / random` — cycle through the folder
- `wallswitcher:set <path|name|index>` — set a specific one
- `wallswitcher:menu` — animated carousel with previews
- `wallswitcher:current` — show the current one in a notification
- Backend **auto**: `swww` when its daemon runs, otherwise `hyprpaper`

## Layout

```
src/main.cpp            — plugin (dispatchers + config + auto backend)
src/version.hpp
scripts/wallmenu.sh     — unified menu: QML carousel, wofi/rofi fallback
carousel/carousel.qml   — animated carousel (PathView: cards slide and overlap)
carousel/carousel-data.js — wallpaper list for the carousel (generated on open)
styles/wofi-wall.css    — card theme for the fallback wofi menu
examples/hyprland.conf.example
Makefile
hyprpm.toml
```

## Install

### 1. Dependencies

```bash
# Arch
sudo pacman -S hyprland hyprpaper wofi
# or rofi instead of wofi:
sudo pacman -S rofi
```

Exactly one backend must autostart: either `swww-daemon` or `hyprpaper`.

### 2. Manual build

```bash
make
hyprctl plugin load "$PWD/wallswitcher.so"
```

Rebuilding after every Hyprland update is mandatory (otherwise `Version mismatch`).

### 3. Via hyprpm

```bash
hyprpm add https://github.com/<you>/xHyprland-wpp
hyprpm enable wallswitcher
```

### 4. Menu script

Without it `wallswitcher:menu` shows an error:

```bash
mkdir -p ~/.config/hypr/scripts
cp scripts/wallmenu.sh carousel/carousel.qml styles/wofi-wall.css ~/.config/hypr/scripts/
chmod +x ~/.config/hypr/scripts/wallmenu.sh
```

The unified menu is an animated carousel (`carousel/carousel.qml`, Qt6 `qml6`,
no new dependencies): cards go one after another, `←/→` slide the strip
with animation (neighbors shrink and slide under the centered one), click highlights,
double-click / Enter applies, Esc / click outside cancels. `R` (or the round button)
spins a roulette: smooth spin-up, 3 laps, smooth slowdown on a random wallpaper
without applying it. The selection returns to the script via `SELECT:` and is
applied through the plugin. Without `qml6`/`script` — fallback: nameless wofi/rofi grid.

## Config (`hyprland.conf`)

```ini
plugin:wallswitcher:folder = ~/Pictures/Wallpapers
plugin:wallswitcher:backend = auto
plugin:wallswitcher:fit_mode = cover
plugin:wallswitcher:transition_type = grow
plugin:wallswitcher:transition_duration = 2.0
plugin:wallswitcher:transition_fps = 60
plugin:wallswitcher:recursive = false
plugin:wallswitcher:notify = true
plugin:wallswitcher:menu_command = auto

exec-once = swww-daemon
# or: exec-once = hyprpaper

bind = SUPER SHIFT, W, wallswitcher:menu
```

Full example: `examples/hyprland.conf.example`.

## How it works

- Scans the folder (`jpg/jpeg/png/webp/bmp/gif/tiff/jxl/avif`), sorts by name.
- State (current wallpaper) lives in `~/.cache/xHyprland-wpp/current.txt`, so `next/prev` wrap around even after restart.
- `swww`: `swww img '<file>' --transition-type ...`
- `hyprpaper` (new versions): `hyprctl hyprpaper wallpaper ',<file>,<fit>'`, with fallback to the old `reload` for compatibility.
- Commands run on a detached thread, the compositor never blocks.
- `menu` runs `wallmenu.sh` with `WALL_DIR` from the config: QML carousel
  (`carousel.qml`), selection as `SELECT:path` → `hyprctl dispatch wallswitcher:set`.
  Fallback without `qml6`: wofi grid (`img:path:text:` + `wofi-wall.css`)
  or rofi (`icon` + `-format i`).

## Manual commands

```bash
hyprctl dispatch wallswitcher:next
hyprctl dispatch wallswitcher:prev
hyprctl dispatch wallswitcher:random
hyprctl dispatch wallswitcher:set "/home/user/Pictures/Wallpapers/night.jpg"
hyprctl dispatch wallswitcher:set "night.jpg"
hyprctl dispatch wallswitcher:set 3
hyprctl dispatch wallswitcher:menu
hyprctl dispatch wallswitcher:current
```

Note: under the Lua config, plain `hyprctl dispatch wallswitcher:...` may not resolve
(V2 dispatchers); use `hyprctl eval 'hl.plugin.wallswitcher.next()'` instead.

## Limits (honest)

- One folder for all monitors. Per-monitor wallpapers are not supported.
- This is a native `.so` plugin: it must be rebuilt for your Hyprland version with the same compiler. If you want "install and forget" — `wallmenu.sh` works without the plugin too.
