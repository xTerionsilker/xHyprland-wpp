# xHyprland-wpp — Hyprland Wallpaper Plugin

`*-wpp` means **wallpaper plugin**.

Official installation guide for `wallswitcher`, a native Hyprland plugin that switches wallpapers from a single folder on all monitors.

What you get after installation:

- `wallswitcher:next / prev / random` — cycle wallpapers
- `wallswitcher:set <path | filename | index>` — set a specific wallpaper
- `wallswitcher:menu` — full-screen carousel with live previews (Photos / Videos / GIFs groups, Up/Down switches group; videos show a cached first-frame thumbnail)
- `wallswitcher:current / info` — show current wallpaper and status
- Backend `auto`: photos use `swww` when its daemon is running, otherwise `hyprpaper`; videos and GIFs play via `mpvpaper`

## 1. Requirements

- Hyprland with plugin headers (`/usr/include/hyprland`), built with the same compiler as Hyprland
- Build tools: `make`, `g++` with C++23 support, `pkg-config`
- Exactly one still-image backend autostarted: `swww-daemon` **or** `hyprpaper`
- For animated wallpapers (videos + GIFs): `mpvpaper` (GIFs fall back to a static frame without it)
- A folder with wallpapers (`jpg`, `jpeg`, `png`, `webp`, `bmp`, `tiff`, `tif`, `jxl`, `avif` photos; `gif`; `mp4`, `mkv`, `webm`, `mov`, `avi`, `m4v`, `flv`, `ogv` videos)
- For the graphical menu (`wallswitcher:menu`), one of:
  - `qml6` (Qt6) + `script(1)` from `util-linux` → animated carousel (recommended)
  - `wofi` → image grid fallback
  - `rofi` → image grid fallback
- For video first-frame previews in the menu: `ffmpegthumbnailer` (preferred) or `ffmpeg`. Without either, video cards fall back to a placeholder icon. Thumbnails are cached in `~/.cache/xHyprland-wpp/thumbs/`.
- Menu typography uses `Adwaita Sans` + `MesloLGLDZ Nerd Font Mono` when installed, with automatic fallback to the system fonts otherwise.

Arch Linux example:

```bash
sudo pacman -S hyprland hyprpaper make gcc pkg-config
# Pick one still backend daemon: hyprpaper (above) or swww
# sudo pacman -S swww
# Animated wallpapers (videos + GIFs):
# sudo pacman -S mpvpaper

# Carousel menu (recommended):
sudo pacman -S qt6-declarative util-linux
# Video first-frame previews (preferred thumbnailer, fallback frame grabber):
sudo pacman -S ffmpegthumbnailer
# Fallback menu (at least one):
sudo pacman -S wofi
```

## 2. Build the plugin

The plugin must be built against your exact Hyprland version. Rebuild it after every Hyprland update.

```bash
git clone https://github.com/xTerion-code/xHyprland-wpp
cd xHyprland-wpp
make
```

Result: `wallswitcher.so` in the project root.

Alternative via `hyprpm`:

```bash
hyprpm add https://github.com/xTerion-code/xHyprland-wpp
hyprpm enable wallswitcher
```

## 3. Install the plugin

```bash
mkdir -p ~/.config/hypr/plugins
cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

Safe update workflow. Never overwrite the `.so` while it is loaded — unload first:

```bash
hyprctl plugin unload ~/.config/hypr/plugins/wallswitcher.so
make
cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

## 4. Install the menu files

Required for `wallswitcher:menu`. Without them the dispatcher shows an error notification.

| Source in this repo | Install to |
|---|---|
| `scripts/wallmenu.sh` | `~/.config/hypr/scripts/wallmenu.sh` |
| `carousel/*.qml` + `carousel/WallUtils.js` | `~/.config/hypr/scripts/` (same filenames, all required) |
| `styles/wofi-wall.css` | `~/.config/hypr/scripts/wofi-wall.css` |

```bash
mkdir -p ~/.config/hypr/scripts ~/.local/bin
cp scripts/wallmenu.sh carousel/*.qml carousel/WallUtils.js styles/wofi-wall.css ~/.config/hypr/scripts/
chmod +x ~/.config/hypr/scripts/wallmenu.sh
ln -sf ~/.config/hypr/scripts/wallmenu.sh ~/.local/bin/xhyprland-wpp-menu
```

The plugin finds the menu automatically in this order:

1. `~/.config/hypr/scripts/wallmenu.sh`
2. `xhyprland-wpp-menu` in `PATH`
3. `wallmenu.sh` in `PATH`

## 5. Configure Hyprland

Create your wallpaper folder if needed:

```bash
mkdir -p ~/Pictures/Wallpapers
```

Autostart exactly one still-image backend daemon, then add the plugin settings.
`mpvpaper` needs no daemon — it is launched on demand for videos/GIFs.

### Classic config (`~/.config/hypr/hyprland.conf`)

```ini
# Backend daemon — exactly one:
exec-once = swww-daemon
# exec-once = hyprpaper

# Load the plugin (adjust if your plugin autoload path differs):
exec-once = hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so

plugin:wallswitcher:folder = ~/Pictures/Wallpapers
plugin:wallswitcher:backend = auto
plugin:wallswitcher:notify = true

bind = SUPER SHIFT, W, wallswitcher:menu
bind = SUPER, W, wallswitcher:next
bind = SUPER SHIFT, Q, wallswitcher:prev
```

### Lua config (`hyprland.lua`)

Load the plugin at the very top of the file, before any `hl.config` block that uses its keys:

```lua
hl.plugin.load("~/.config/hypr/plugins/wallswitcher.so")

hl.exec_once("swww-daemon")
-- or: hl.exec_once("hyprpaper")

hl.config({
  ["plugin:wallswitcher:folder"] = "~/Pictures/Wallpapers",
  ["plugin:wallswitcher:backend"] = "auto",
  ["plugin:wallswitcher:notify"] = true,
})

hl.bind("SUPER SHIFT", "W", function() hl.plugin.wallswitcher.menu() end)
hl.bind("SUPER", "W", function() hl.plugin.wallswitcher.next() end)
hl.bind("SUPER SHIFT", "Q", function() hl.plugin.wallswitcher.prev() end)
```

### Options

| Key | Default | Description |
|---|---|---|
| `plugin:wallswitcher:folder` | `~/Pictures/Wallpapers` | Wallpaper folder (`~` is expanded). |
| `plugin:wallswitcher:backend` | `auto` | `auto` \| `swww` \| `hyprpaper`. `auto` uses `swww` when its daemon responds, otherwise `hyprpaper`. Still photos only; videos/GIFs always use `mpvpaper`. |
| `plugin:wallswitcher:fit_mode` | `cover` | hyprpaper fit: `cover` \| `contain` \| `tile` \| `fill`. |
| `plugin:wallswitcher:transition_type` | `grow` | swww `--transition-type`. |
| `plugin:wallswitcher:transition_duration` | `2.0` | swww `--transition-duration` in seconds. |
| `plugin:wallswitcher:transition_fps` | `60` | swww `--transition-fps`. |
| `plugin:wallswitcher:recursive` | `false` | Scan subfolders when `true`. |
| `plugin:wallswitcher:notify` | `true` | Notifications for switches. Errors always notify. |
| `plugin:wallswitcher:menu_command` | `auto` | `auto` (search order from step 4) or a custom menu command. |
| `plugin:wallswitcher:mpv_options` | `no-audio loop` | `mpvpaper -o` options for video/GIF playback (dashless, e.g. `no-audio loop`). |

## 6. Verify the installation

```bash
hyprctl plugin list
hyprctl dispatch wallswitcher:info
hyprctl dispatch wallswitcher:next
hyprctl dispatch wallswitcher:menu
```

Expected:

- `hyprctl plugin list` shows `wallswitcher`.
- `wallswitcher:info` shows a notification like `12 wallpapers (8 photos, 3 videos, 1 gifs), backend=swww`.
- `wallswitcher:menu` opens the carousel (or wofi/rofi fallback). Up/Down switches Photos / Videos / GIFs; an empty group shows an empty card.
- Current wallpaper is stored in `~/.cache/xHyprland-wpp/current.txt`.

Under a Lua config, dispatchers are called through Lua instead:

```bash
hyprctl eval 'hl.plugin.wallswitcher.info()'
hyprctl eval 'hl.plugin.wallswitcher.next()'
hyprctl eval 'hl.plugin.wallswitcher.menu()'
```

## 7. Troubleshooting (install only)

| Symptom | Fix |
|---|---|
| `Version mismatch (headers != running hyprland)` | Rebuild against the running Hyprland: unload → `make` → load (see step 3). |
| `menu script not found` | Repeat step 4, or set `plugin:wallswitcher:menu_command` to the full path of `wallmenu.sh`. |
| Carousel opens but selection never applies | Install `qml6` and `script(1)`; `qml` without `6` is Qt5 and is not supported. Run `~/.config/hypr/scripts/wallmenu.sh` from a terminal to see errors. |
| Video cards show a ▶ placeholder instead of a preview | Install `ffmpegthumbnailer` (or `ffmpeg`), delete stale thumbnails if needed (`rm ~/.cache/xHyprland-wpp/thumbs/*`), and reopen the menu. |
| `folder empty or not found` | Check `plugin:wallswitcher:folder` and file extensions. |
| `hyprctl dispatch wallswitcher:...` fails under Lua config | Expected. Use `hyprctl eval 'hl.plugin.wallswitcher.next()'` etc. |
| Wrong backend used | Autostart exactly one still daemon, or force `plugin:wallswitcher:backend = swww` / `hyprpaper`. |
| `mpvpaper not found` on video/GIF | Install `mpvpaper` (`sudo pacman -S mpvpaper`). GIFs show a static frame until then. |

Still failing? Check:

```bash
hyprctl plugin list
hyprctl configerrors
cat ~/.cache/xHyprland-wpp/current.txt
```

## 8. Uninstall

```bash
hyprctl plugin unload ~/.config/hypr/plugins/wallswitcher.so
rm ~/.config/hypr/plugins/wallswitcher.so
rm ~/.config/hypr/scripts/wallmenu.sh ~/.config/hypr/scripts/carousel.qml ~/.config/hypr/scripts/Backdrop.qml ~/.config/hypr/scripts/Header.qml ~/.config/hypr/scripts/Caption.qml ~/.config/hypr/scripts/Filmstrip.qml ~/.config/hypr/scripts/WallpaperCard.qml ~/.config/hypr/scripts/HintBar.qml ~/.config/hypr/scripts/RouletteButton.qml ~/.config/hypr/scripts/WallUtils.js ~/.config/hypr/scripts/wofi-wall.css
rm ~/.local/bin/xhyprland-wpp-menu
```

Then remove the `plugin:wallswitcher:*` lines and keybindings from your Hyprland config.
