# AGENTS.md — xHyprland-wpp

## Standing user rules
- Commit only when explicitly asked. Messages in English. Never `git push`.
- Plugin workflow on the live machine: `hyprctl plugin unload <path>` FIRST,
  then rebuild/edit, then `hyprctl plugin load <path>`. Never overwrite or
  reload the `.so` while it is loaded — that takes the compositor down.
- Local install paths (user's machine): plugin `~/.config/hypr/plugins/wallswitcher.so`,
  menu files `~/.config/hypr/scripts/` (`wallmenu.sh`, `carousel.qml`, `wofi-wall.css`),
  alias `~/.local/bin/xhyprland-wpp-menu`. Keep `README.md` install section in sync.

## What this is
- `src/main.cpp` — native Hyprland C++ plugin (`wallswitcher.so`, `make`). Dispatchers
  `wallswitcher:next/prev/random/set/menu/current` + Lua functions `hl.plugin.wallswitcher.*`.
- `scripts/wallmenu.sh` — the single unified menu. Tries QML carousel first,
  falls back to wofi grid, then rofi. Parses `SELECT:` lines from stdout.
- `carousel/carousel.qml` — animated PathView carousel (QtQuick, run with `qml6`).
  Data via `carousel-data.js` (`var files = [...]`), rewritten by the script each launch.
- `styles/wofi-wall.css` — theme for the wofi fallback only.

## Gotchas (all verified the hard way)
- **Lua config can't see V2 dispatchers.** Every dispatcher must be duplicated via
  `HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", ...)`. Lua binds use
  `hl.bind("...", function() hl.plugin.wallswitcher.next() end)`.
- **`hyprctl dispatch wallswitcher:...` fails under Lua config** (routes through Lua eval).
  The script applies wallpapers via `hyprctl eval 'hl.plugin.wallswitcher.set("...")'` first.
- **Plugin must load before any `hl.config` using its keys**: `hl.plugin.load(...)` goes
  at the very top of `hyprland.lua`. Rebuild the `.so` after every Hyprland update
  (same compiler/headers) or it throws `Version mismatch`.
- **`qml` is Qt5 (5.15), `qml6` is Qt6.** The QML uses unversioned imports — run only with `qml6`.
- **`qml6` swallows `console.log` when stdout is a pipe.** The script runs it under a pty
  (`script -qec ...`) and parses lines looking like `qml: SELECT:/path`.
- **`PathView` has no `highlightMoveVelocity`** (ListView-only). Scroll speed is
  `highlightMoveDuration` only (currently 180ms).
- **wofi image format** is `img:<path>:text:<label>`; empty label renders image-only.
  Image size via `--define=image_size=N` (default 32). Disable its cache with
  `--cache-file /dev/null` for stable order.

## Verify (no display needed)
- `bash -n scripts/wallmenu.sh`, `qmllint carousel/carousel.qml`
- Offscreen run (needs a `carousel-data.js` with real files next to the QML):
  `QT_QPA_PLATFORM=offscreen timeout 20 qml6 carousel.qml -- --smoke` → quits via timer;
  `--smoke-select N` → prints `SELECT:<path>`; `--smoke-roulette` → prints
  `ROULETTE landed=<i> steps=<n>` and never `SELECT`. Wrap in
  `script -qec ...` (pty) or console output is suppressed — same as the wrapper does.
- Live checks need the user's screen: `hyprctl plugin list`, `hyprctl hyprpaper listactive`,
  `hyprctl configerrors`, `~/.cache/xHyprland-wpp/current.txt`.
