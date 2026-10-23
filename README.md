# xHyprland-wpp — Hyprland Wallpaper Plugin

[![Hyprland](https://img.shields.io/badge/Hyprland-Plugin-00acc1?style=for-the-badge&logo=arch-linux&logoColor=white)](https://hyprland.org/)
[![C++23](https://img.shields.io/badge/C%2B%2B-23-00599C?style=for-the-badge&logo=c%2B%2B&logoColor=white)](https://isocpp.org/)
[![Qt6](https://img.shields.io/badge/Qt-6.x-41CD52?style=for-the-badge&logo=qt&logoColor=white)](https://qt.io/)
[![Wayland](https://img.shields.io/badge/Wayland-Native-FF6F00?style=for-the-badge&logo=wayland&logoColor=white)](https://wayland.freedesktop.org/)
[![Version](https://img.shields.io/badge/version-2.1.0-b91c1c?style=for-the-badge&logo=github&logoColor=white)](https://github.com/xTerionsilker/xHyprland-wpp)

**xHyprland-wpp** (*wallpaper plugin*) is a native C++23 Hyprland plugin (`wallswitcher`) paired with a Qt6 Wayland gallery menu (thumbnail grid + group rail + preview pane). It switches and manages desktop wallpapers across all connected monitors with zero-exception crash safety, backend abstraction for `swww` and `hyprpaper`, and support for both classic `hyprland.conf` and modern `hyprland.lua` configurations.

Current version is **2.1.0**. The whole UI follows a red-black theme: the QML gallery, the `wofi` grid and the `rofi` grid all share the same `#0d0000` surface with `#ef4444` accents.

---

## Table of Contents

- [Features](#features)
- [Architecture & Menu Hierarchy](#architecture--menu-hierarchy)
- [Requirements](#requirements)
- [Installation & Build](#installation--build)
  - [1. Compile the Plugin](#1-compile-the-plugin)
  - [2. Deploy the Plugin (.so)](#2-deploy-the-plugin-so)
  - [3. Install the Gallery Menu](#3-install-the-gallery-menu)
  - [Alternative: Install via hyprpm](#alternative-install-via-hyprpm)
- [Configuration](#configuration)
  - [Classic Configuration (hyprland.conf)](#classic-configuration-hyprlandconf)
  - [Lua Configuration (hyprland.lua)](#lua-configuration-hyprlandlua)
  - [Options Reference](#options-reference)
- [Dispatchers & Lua API](#dispatchers--lua-api)
- [Interactive Gallery Controls](#interactive-gallery-controls)
  - [Wallpaper Groups](#wallpaper-groups)
- [Backends](#backends)
- [Verification & Diagnostics](#verification--diagnostics)
- [Troubleshooting](#troubleshooting)
- [Uninstallation](#uninstallation)

---

## Features

↑ [Table of Contents](#table-of-contents)

- **Native Hyprland Plugin (`wallswitcher.so`)**:
  - Runs in-process with Hyprland for zero-latency execution.
  - Crash-hardened boundary: every dispatcher and callback is strictly guarded to prevent exceptions from bubbling into the compositor.
  - Dual API: all dispatchers (`wallswitcher:*`) are duplicated as native Lua functions (`hl.plugin.wallswitcher.*`).
- **Interactive Qt6 Gallery Menu**:
  - Full-screen thumbnail grid showing dozens of wallpapers at once, with a live preview pane (name, group, position, resolution).
  - Group rail: subfolders of the wallpaper folder become filter chips (`All` + one per group); the list stays flat, group-sorted.
  - Active wallpaper indicator: the currently active system wallpaper carries a red `NOW` badge and glowing outline.
  - Mouse handling: wheel/drag scroll the list (no wallpaper browsing), click selects, double click applies, right-click is inert.
  - Keyboard-first navigation: arrows browse the grid, `Tab` / `0-9` filter groups, `Enter` applies, `Esc` cancels.
- **Backend Abstraction (`auto`)**:
  - Dynamically probes and routes calls to `swww` (with configurable transitions) or `hyprpaper`.
  - Non-blocking fork design with cached backend checks to prevent micro-stutter during rapid switching.
- **Multi-Monitor Wallpaper Synchronization**:
  - Applies wallpapers across all active outputs automatically.
- **Wide Format Support**:
  - Discovers `.jpg`, `.jpeg`, `.png`, `.webp`, `.bmp`, `.tiff`, `.tif`, `.jxl`, and `.avif` images with optional recursive folder scanning.
  - Subfolders become wallpaper groups (see [Wallpaper Groups](#wallpaper-groups)).
- **Multi-Tier Menu Fallback**:
  - Tries the Qt6 gallery first; falls back gracefully to `wofi` image grid, then `rofi` grid if Qt6 is unavailable.

---

## Architecture & Menu Hierarchy

↑ [Table of Contents](#table-of-contents)

```text
xHyprland-wpp/
├── src/                      # Native Hyprland C++ plugin
│   ├── main.cpp              # Plugin entry point, registration & life-cycle
│   ├── dispatchers.cpp       # Dispatchers (next, prev, random, set, menu, current, info)
│   ├── lua_api.cpp           # Lua function bindings (hl.plugin.wallswitcher.*)
│   ├── backend.cpp           # swww / hyprpaper execution & detection
│   ├── config.cpp            # Hyprland config option handlers
│   ├── wallpapers.cpp        # Filesystem scanner, group sorting & index lookup
│   ├── state.cpp             # current.txt persistence (load/save active path)
│   ├── exec.cpp              # Detached shell runner + notifications
│   ├── util.cpp              # String/path/shell helpers (expandUser, isPhoto, …)
│   ├── globals.cpp           # Shared plugin/config handles
│   └── version.hpp           # WALLSWITCHER_VERSION (current: 2.1.0)
├── scripts/
│   └── wallmenu.sh           # Unified launcher script (QML -> wofi -> rofi)
├── carousel/                 # Qt6 QML modular gallery
│   ├── carousel.qml          # Window, gallery state machine & keyboard nav
│   ├── GroupRail.qml         # Group filter chips (All + subfolders)
│   ├── PhotoGrid.qml         # Uniform thumbnail grid (root IS the GridView)
│   ├── PhotoCell.qml         # Thumbnail delegate (thumb + name + NOW badge)
│   ├── PreviewPane.qml       # Large preview of the focused wallpaper + meta
│   ├── Backdrop.qml          # Blurred live backdrop & particle vignette
│   ├── HintBar.qml           # Bottom key hints
│   └── WallUtils.js          # Pure path & string helper library
└── styles/
    └── wofi-wall.css         # Theme stylesheet for the wofi grid fallback
```

---

## Requirements

↑ [Table of Contents](#table-of-contents)

### Build Dependencies

↑ [Table of Contents](#table-of-contents)

- **Hyprland** with development headers installed (`/usr/include/hyprland`).
- Modern C++ compiler with **C++23** support (`g++ >= 13` or `clang++ >= 16`).
- `make` and `pkg-config`.

### Runtime Dependencies

↑ [Table of Contents](#table-of-contents)

- Exactly **one** active still-image wallpaper daemon autostarted:
  - `swww-daemon` (recommended for smooth transitions), **OR**
  - `hyprpaper`
- For the interactive gallery menu:
  - `qml6` (from `qt6-declarative`)
  - `script(1)` (from `util-linux`, required to provide a pty for QML output parsing)
- Fonts (with automatic system fallbacks):
  - `Adwaita Sans`
  - `MesloLGLDZ Nerd Font Mono` (or any Nerd Font Mono)
- *(Optional fallback menus)*: `wofi` or `rofi`

### Package Manager Installation Examples

↑ [Table of Contents](#table-of-contents)

**Arch Linux / Manjaro:**
```bash
sudo pacman -S hyprland hyprpaper make gcc pkg-config qt6-declarative util-linux
# If using swww instead of hyprpaper:
# sudo pacman -S swww
# Optional fallback menu:
# sudo pacman -S wofi
```

**Fedora:**
```bash
sudo dnf install hyprland-devel gcc-c++ make pkgconf-pkg-config qt6-qtdeclarative util-linux
```

---

## Installation & Build

↑ [Table of Contents](#table-of-contents)

> ⚠️ **Hard Safety Rule — Never Overwrite the Loaded `.so`**
> Overwriting or rebuilding `wallswitcher.so` in-place while it is loaded by Hyprland replaces an active file handle and can crash the compositor. Always unload the plugin first before copying a new build.

### 1. Compile the Plugin

↑ [Table of Contents](#table-of-contents)

Clone the repository and build the shared library in the project directory:

```bash
git clone https://github.com/xTerionsilker/xHyprland-wpp.git
cd xHyprland-wpp
make
```

This compiles `./wallswitcher.so` in the current working directory.

### 2. Deploy the Plugin (.so)

↑ [Table of Contents](#table-of-contents)

Create the Hyprland plugins directory, copy the shared object, and load it into your running session:

```bash
mkdir -p ~/.config/hypr/plugins
cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

#### Safe Update Sequence
Whenever updating or rebuilding the plugin, always run this exact sequence:

```bash
hyprctl plugin unload ~/.config/hypr/plugins/wallswitcher.so
make
cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

### 3. Install the Gallery Menu

↑ [Table of Contents](#table-of-contents)

The graphical menu files must reside side-by-side in `~/.config/hypr/scripts/`:

```bash
mkdir -p ~/.config/hypr/scripts ~/.local/bin

# Copy menu script and modular QML components
cp scripts/wallmenu.sh ~/.config/hypr/scripts/
cp carousel/*.qml carousel/WallUtils.js ~/.config/hypr/scripts/
cp styles/wofi-wall.css ~/.config/hypr/scripts/

# Ensure executable permissions and create user alias
chmod +x ~/.config/hypr/scripts/wallmenu.sh
ln -sf ~/.config/hypr/scripts/wallmenu.sh ~/.local/bin/xhyprland-wpp-menu
```

The plugin discovers the menu in the following search order:
1. `~/.config/hypr/scripts/wallmenu.sh`
2. `xhyprland-wpp-menu` in your `$PATH`
3. `wallmenu.sh` in your `$PATH`

### Alternative: Install via hyprpm

↑ [Table of Contents](#table-of-contents)

```bash
hyprpm add https://github.com/xTerionsilker/xHyprland-wpp
hyprpm enable wallswitcher
```

*(Note: Menu files must still be copied to `~/.config/hypr/scripts/` as shown in Step 3).*

---

## Configuration

↑ [Table of Contents](#table-of-contents)

### Classic Configuration (`hyprland.conf`)

↑ [Table of Contents](#table-of-contents)

Add the following to your `~/.config/hypr/hyprland.conf`:

```ini
# Autostart your wallpaper backend (choose one):
exec-once = swww-daemon
# exec-once = hyprpaper

# Load the plugin at startup:
exec-once = hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so

# Plugin configuration:
plugin:wallswitcher:folder = ~/Pictures/Wallpapers
plugin:wallswitcher:backend = auto
plugin:wallswitcher:recursive = false
plugin:wallswitcher:notify = true

# swww transition settings (if using swww):
plugin:wallswitcher:transition_type = grow
plugin:wallswitcher:transition_duration = 2.0
plugin:wallswitcher:transition_fps = 60

# hyprpaper fit mode (if using hyprpaper):
plugin:wallswitcher:fit_mode = cover

# Keybindings:
bind = SUPER SHIFT, W, wallswitcher:menu
bind = SUPER, W, wallswitcher:next
bind = SUPER SHIFT, Q, wallswitcher:prev
bind = SUPER, R, wallswitcher:random
```

### Lua Configuration (`hyprland.lua`)

↑ [Table of Contents](#table-of-contents)

> 💡 **Important for Lua configurations**:
> `hl.plugin.load(...)` must be called at the very top of `hyprland.lua` before any `hl.config` table using its keys. Dispatchers are invoked using the native Lua API (`hl.plugin.wallswitcher.*`).

```lua
-- 1. Load plugin first
hl.plugin.load("~/.config/hypr/plugins/wallswitcher.so")

-- 2. Autostart backend daemon
hl.exec_once("swww-daemon")
-- or: hl.exec_once("hyprpaper")

-- 3. Configure plugin options
hl.config({
  ["plugin:wallswitcher:folder"] = "~/Pictures/Wallpapers",
  ["plugin:wallswitcher:backend"] = "auto",
  ["plugin:wallswitcher:recursive"] = false,
  ["plugin:wallswitcher:notify"] = true,
  ["plugin:wallswitcher:transition_type"] = "grow",
  ["plugin:wallswitcher:transition_duration"] = 2.0,
  ["plugin:wallswitcher:transition_fps"] = 60,
  ["plugin:wallswitcher:fit_mode"] = "cover",
})

-- 4. Keybindings
hl.bind("SUPER SHIFT", "W", function() hl.plugin.wallswitcher.menu() end)
hl.bind("SUPER", "W", function() hl.plugin.wallswitcher.next() end)
hl.bind("SUPER SHIFT", "Q", function() hl.plugin.wallswitcher.prev() end)
hl.bind("SUPER", "R", function() hl.plugin.wallswitcher.random() end)
```

---

## Options Reference

↑ [Table of Contents](#table-of-contents)

| Key | Type | Default | Description |
|---|---|---|---|
| `plugin:wallswitcher:folder` | string | `~/Pictures/Wallpapers` | Absolute or `~`-relative path to the wallpaper directory. |
| `plugin:wallswitcher:backend` | string | `auto` | Backend selector: `auto`, `swww`, or `hyprpaper`. `auto` prefers `swww` if its daemon responds, falling back to `hyprpaper`. |
| `plugin:wallswitcher:recursive` | bool | `false` | Scan subdirectories recursively. Subfolders become gallery groups (group-sorted flat list). |
| `plugin:wallswitcher:notify` | bool | `true` | Display desktop notifications upon wallpaper switch. Errors always notify. |
| `plugin:wallswitcher:menu_command` | string | `auto` | Command invoked by `wallswitcher:menu`. `auto` checks standard locations. |
| `plugin:wallswitcher:transition_type` | string | `grow` | `swww` transition animation: `none`, `simple`, `fade`, `left`, `right`, `top`, `bottom`, `wipe`, `wave`, `grow`, `center`, `outer`, `random`. |
| `plugin:wallswitcher:transition_duration` | float | `2.0` | `swww` transition duration in seconds. |
| `plugin:wallswitcher:transition_fps` | int | `60` | `swww` transition frame rate. |
| `plugin:wallswitcher:fit_mode` | string | `cover` | `hyprpaper` image scaling mode: `cover`, `contain`, `tile`, or `fill`. |

---

## Dispatchers & Lua API

↑ [Table of Contents](#table-of-contents)

Every dispatcher is accessible via `hyprctl dispatch` (classic) and `hl.plugin.wallswitcher` (Lua):

| Dispatcher | Lua Function | Parameters | Description |
|---|---|---|---|
| `wallswitcher:next` | `hl.plugin.wallswitcher.next()` | *none* | Switch to the next wallpaper in group order (subfolder, then filename). |
| `wallswitcher:prev` | `hl.plugin.wallswitcher.prev()` | *none* | Switch to the previous wallpaper in group order (subfolder, then filename). |
| `wallswitcher:random` | `hl.plugin.wallswitcher.random()` | *none* | Switch to a random wallpaper from the collection. |
| `wallswitcher:set` | `hl.plugin.wallswitcher.set(arg)` | `<path \| filename \| index>` | Apply a specific wallpaper by absolute path, filename, or 0-based index. |
| `wallswitcher:menu` | `hl.plugin.wallswitcher.menu()` | *none* | Open the graphical gallery selector menu. |
| `wallswitcher:current` | `hl.plugin.wallswitcher.current()` | *none* | Display a notification with the currently active wallpaper path. |
| `wallswitcher:info` | `hl.plugin.wallswitcher.info()` | *none* | Display status notification (total count, active backend, current image). |

### CLI / Terminal Usage

↑ [Table of Contents](#table-of-contents)

```bash
# Classic hyprctl dispatch:
hyprctl dispatch wallswitcher:next
hyprctl dispatch wallswitcher:set "wallpaper.png"
hyprctl dispatch wallswitcher:menu

# Under a Lua configuration (via hyprctl eval):
hyprctl eval 'hl.plugin.wallswitcher.next()'
hyprctl eval 'hl.plugin.wallswitcher.set("/path/to/image.jpg")'
hyprctl eval 'hl.plugin.wallswitcher.menu()'
```

---

## Interactive Gallery Controls

↑ [Table of Contents](#table-of-contents)

When `wallswitcher:menu` opens, the gallery displays your collection as a thumbnail grid with a live preview pane:

### Mouse Navigation

↑ [Table of Contents](#table-of-contents)

The right button is deliberately inert — mouse input is left button and wheel only.
- **Scroll Wheel / Drag**: Scroll the wallpaper list. The wheel is tuned for fast browsing (400 px per notch, with touchpad acceleration), but it never changes the wallpaper; the focused cell only moves via `currentIndex` (arrow keys, click, or group jump).
- **Left Mouse Button (LMB)**: Click a thumbnail or group chip to select / filter.
- **Double Click (LMB)**: Apply the clicked wallpaper.
- **Double Click (LMB) on the preview pane**: Apply the focused wallpaper.
- **Click Outside (LMB)**: Cancel and dismiss the menu.

### Keyboard Navigation

↑ [Table of Contents](#table-of-contents)

- **`←` / `→` / `↑` / `↓`**: Browse the grid.
- **`PgUp` / `PgDn`**: Jump one grid page.
- **`Home` / `End`**: Jump directly to the first or last wallpaper.
- **`Tab` / `Shift+Tab`**: Cycle through groups (subfolders).
- **`0–9`**: Jump directly to a group (`0` = All).
- **`Enter` / `Return`**: Confirm and apply the current selection.
- **`Esc`**: Cancel and close the gallery.

### Visual Indicators

↑ [Table of Contents](#table-of-contents)

- **Red NOW Badge + Glow**: The wallpaper currently active in your system carries a red `NOW` badge with a glowing outline (`#f87171`), making it easy to identify even when browsing other groups.

### Wallpaper Groups

↑ [Table of Contents](#table-of-contents)

Subfolders of the wallpaper folder become groups (`mono`, `purple`, `red`, …):
- Requires `plugin:wallswitcher:recursive = true` (or `= 1`).
- The collection stays one flat list — no separators — sorted by subfolder name, then filename. Root-level files come first.
- The same order drives everything: `next` / `prev` cycling, the gallery grid, and the `wofi` / `rofi` fallbacks.
- In the gallery, each group gets a filter chip (`All` + one per group) with a live count; the header shows `N wallpapers · M groups · <active>`.
- Data bridge: `wallmenu.sh` writes `carousel-data.js` with `var files` (legacy flat paths), `var current`, `var folder`, and `var items = [{path, group}, ...]` (group-sorted), which the QML reads at launch.

---

## Backends

↑ [Table of Contents](#table-of-contents)

### Automatic Detection (`auto`)

↑ [Table of Contents](#table-of-contents)

When `plugin:wallswitcher:backend` is set to `auto`, the plugin periodically probes `swww query` with a 2-second timeout and caches the result for 10 seconds.
- If `swww-daemon` is responsive, transitions and updates route via `swww img`.
- If `swww` is not responding or not installed, the plugin falls back to `hyprpaper` IPC (`hyprctl hyprpaper preload` and `wallpaper`).

### Persistence

↑ [Table of Contents](#table-of-contents)

The currently active wallpaper path is cached in `~/.cache/xHyprland-wpp/current.txt`. You can inspect this file or query it from your own status bars and scripts:

```bash
cat ~/.cache/xHyprland-wpp/current.txt
```

---

## Verification & Diagnostics

↑ [Table of Contents](#table-of-contents)

Verify that your plugin and environment are running properly:

```bash
# 1. Check loaded plugin status
hyprctl plugin list

# 2. Check for Hyprland configuration syntax errors
hyprctl configerrors

# 3. Test plugin status dispatcher (classic config)
hyprctl dispatch wallswitcher:info
# Under a Lua config use instead:
# hyprctl eval 'hl.plugin.wallswitcher.info()'

# 4. Check active backend output
hyprctl hyprpaper listactive 2>/dev/null || swww query 2>/dev/null
```

---

## Troubleshooting

↑ [Table of Contents](#table-of-contents)

| Symptom | Cause | Solution |
|---|---|---|
| `Version mismatch (headers != running hyprland)` | Plugin was compiled against different Hyprland headers than the running compositor. | Rebuild the plugin using the safe sequence: unload → `make` → copy → load. |
| `menu script not found` | `wallmenu.sh` is not located at `~/.config/hypr/scripts/wallmenu.sh` or in `$PATH`. | Copy menu files to `~/.config/hypr/scripts/` and ensure execution permissions (`chmod +x`). |
| Gallery opens but selection never applies | Qt6 output swallowed or missing `script(1)`. | Ensure `qt6-declarative` and `util-linux` are installed. Run `~/.config/hypr/scripts/wallmenu.sh` manually in a terminal to inspect output. |
| `folder empty or not found` | The folder specified in `plugin:wallswitcher:folder` does not exist or contains no supported image formats. | Check folder path and verify it contains supported image files (`.jpg`, `.png`, `.webp`, etc.). |
| `hyprctl dispatch wallswitcher:*` fails under Lua config | Hyprland Lua routes dispatchers through Lua evaluation. | Use `hl.plugin.wallswitcher.*` in Lua binds, or `hyprctl eval 'hl.plugin.wallswitcher.*()'` from terminal. |
| Wrong backend is being used | Both `swww-daemon` and `hyprpaper` are running simultaneously. | Ensure only one backend daemon autostarts, or explicitly set `plugin:wallswitcher:backend = swww` / `hyprpaper`. |

---

## Uninstallation

↑ [Table of Contents](#table-of-contents)

To cleanly remove `xHyprland-wpp` from your system:

```bash
# Unload and delete plugin
hyprctl plugin unload ~/.config/hypr/plugins/wallswitcher.so
rm -f ~/.config/hypr/plugins/wallswitcher.so

# Remove menu scripts and carousel components
rm -f ~/.config/hypr/scripts/wallmenu.sh \
      ~/.config/hypr/scripts/carousel.qml \
      ~/.config/hypr/scripts/Backdrop.qml \
      ~/.config/hypr/scripts/GroupRail.qml \
      ~/.config/hypr/scripts/PhotoGrid.qml \
      ~/.config/hypr/scripts/PhotoCell.qml \
      ~/.config/hypr/scripts/PreviewPane.qml \
      ~/.config/hypr/scripts/HintBar.qml \
      ~/.config/hypr/scripts/WallUtils.js \
      ~/.config/hypr/scripts/wofi-wall.css

# Remove launcher alias
rm -f ~/.local/bin/xhyprland-wpp-menu
```

Finally, remove any `plugin:wallswitcher:*` configuration lines and keybindings from your `hyprland.conf` or `hyprland.lua`.

---

## License

↑ [Table of Contents](#table-of-contents)

Distributed under the MIT License. See `LICENSE` for more information.
