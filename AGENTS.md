# AGENTS.md — xHyprland-wpp

## 0. Hard safety rules (always apply, no exceptions)

### Rule 1 — Never touch the loaded `.so`

When modifying the project, do not touch, overwrite, rebuild in place,
or reload the currently loaded plugin file. This crashes the compositor.

Loaded file on the live machine:

- `~/.config/hypr/plugins/wallswitcher.so`

Forbidden while loaded:

- `make` that overwrites the loaded `.so` in place
- `cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so` while loaded
- `hyprctl plugin reload`, overwriting + re-loading without unload
- Any edit/build step that replaces the open file handle

Safe pattern: build to the repo (`./wallswitcher.so`), edit sources freely,
and only copy to the install path **after** unloading.

### Rule 2 — Deploy sequence: unload → rebuild → load

Upon a user request to deploy (install / update / rebuild the live plugin),
always run in this exact order:

```bash
hyprctl plugin unload ~/.config/hypr/plugins/wallswitcher.so
make
cp wallswitcher.so ~/.config/hypr/plugins/wallswitcher.so
hyprctl plugin load ~/.config/hypr/plugins/wallswitcher.so
```

1. `unload` FIRST — free the running `.so` handle.
2. `rebuild` (`make`) + copy — only while unloaded.
3. `load` the new version — last step only.

Never skip step 1. Never combine steps 2–3 while the old version is loaded.
If unload fails because the plugin is not loaded, continue with rebuild + load.

## Standing user rules

- All work, commits, and pushes must strictly target the `in-dev` branch. Never merge anything into `main` or commit directly to `main`.
- Commit only when explicitly asked. Messages in English. Never `git push`.
- Local install paths (user's machine): plugin `~/.config/hypr/plugins/wallswitcher.so`,
  menu files `~/.config/hypr/scripts/` (`wallmenu.sh`, `carousel/*.qml` + `WallUtils.js`, `wofi-wall.css`),
  alias `~/.local/bin/xhyprland-wpp-menu`. Keep `README.md` install section in sync.

## What this is

- `src/main.cpp` — native Hyprland C++ plugin (`wallswitcher.so`, `make`). Dispatchers
  `wallswitcher:next/prev/random/set/menu/current/info` + Lua functions `hl.plugin.wallswitcher.*`
  (same list, including `info`). Crash-hardened (since v1.1.0): no exception ever escapes into
  the compositor (see rules below).
- `scripts/wallmenu.sh` — the single unified menu. Tries QML carousel first,
  falls back to wofi grid, then rofi. Parses `SELECT:` lines from stdout.
- `carousel/carousel.qml` — gallery state machine (allItems/groupList/
  visibleItems, keyboard nav, smoke wiring). Presentational pieces live
  next to it, one component per file: `Backdrop` / `GroupRail` /
  `PhotoGrid` (root IS the GridView) / `PhotoCell` / `PreviewPane` /
  `HintBar` (state in via props, events out via signals) + `WallUtils.js`
  (pure helpers, `.pragma library`). Install requires ALL of them side by side —
  sibling imports resolve relative to `carousel.qml`.
  Data via `carousel-data.js` (`var files` legacy + `var current` +
  `var folder` + `var items = [{path, group}, ...]`, group-sorted),
  rewritten by the script each launch.
- `styles/wofi-wall.css` — theme for the wofi fallback only.

## Gotchas (all verified the hard way)

- **Lua config can't see V2 dispatchers.** Every dispatcher must be duplicated via
  `HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", ...)`. Lua binds use
  `hl.bind("...", function() hl.plugin.wallswitcher.next() end)`.
- **`hyprctl dispatch wallswitcher:...` fails under Lua config** (routes through Lua eval).
  The script applies wallpapers via `hyprctl eval 'hl.plugin.wallswitcher.set("...")'` first.
- **Plugin must load before any `hl.config` using its keys**: `hl.plugin.load(...)` goes
  at the very top of `hyprland.lua`. Rebuild the `.so` after every Hyprland update
  (same compiler/headers) or it notifies `Version mismatch` and refuses to init
  (since v1.1.0 it returns gracefully — never throws across the plugin boundary).
- **`qml` is Qt5 (5.15), `qml6` is Qt6.** The QML uses unversioned imports — run only with `qml6`.
- **`qml6` swallows `console.log` when stdout is a pipe.** The script runs it under a pty
  (`script -qec ...`) and parses lines looking like `qml: SELECT:/path`.
- **Mouse: no right button, wheel only scrolls.** RMB is removed everywhere (cells, preview,
  backdrop); cells apply on double click only. Wheel/drag DO scroll the grid (default
  Flickable) but must never browse wallpapers — the backdrop `stepped` signal is gone, so
  nothing maps wheel to wallpaper switching. Don't "fix" the grid with `interactive: false`.
- **Grid keyboard nav is manual.** `GridView` arrow/page keys are handled via
  `Keys.onPressed` on the grid (moveCurrentIndex*, page step from cell size).
  `Tab` cycles groups, `0–9` jumps to a group. After a rail click or filter
  rebuild, set `grid.focus = true` or keys go nowhere.
- **wofi image format** is `img:<path>:text:<label>`; empty label renders image-only.
  Image size via `--define=image_size=N` (default 32). Disable its cache with
  `--cache-file /dev/null` for stable order.

## Crash-safety rules (since v1.1.0, learned by killing the compositor)

- **Never throw across the plugin boundary.** Any exception escaping `pluginInit`,
  a dispatcher, or a Lua callback = `std::terminate` = dead compositor. `PLUGIN_INIT`
  is fully try/catch-wrapped and returns a description instead of throwing;
  every dispatcher goes through `guardDispatch`, every Lua function swallows.
- **Never call `HyprlandAPI::reloadConfig()` from `PLUGIN_INIT`.** It re-enters
  config parsing mid-load and can hang/crash. Config values are picked up without it.
- **Null-check every config handle.** `C_FOLDER->value()` without a guard crashed
  `onSet` when config wasn't ready. Use `cfgFolder()` / guarded accessors.
- **Gate on unload.** `PLUGIN_EXIT` sets `G_EXITING`, resets the config `SP`s and
  nulls `PHANDLE`; `notify()` and `guardDispatch` bail out when exiting/unloaded.
- **Detached threads must own their data and swallow.** `runDetached` captures the
  command string by value and try/catches inside — a throw in a detached thread
  kills the whole process, and capturing `this`/handles is UAF after unload.
- **No blocking forks on the compositor thread without a leash.** `swww query`
  runs under `timeout 2` and its result is cached 10s (`effectiveBackend`); rapid
  `next/prev` spam must not fork per press.

## Verify (no display needed)

- `bash -n scripts/wallmenu.sh`, `qmllint carousel/*.qml` (all of them)
- Offscreen run (needs a `carousel-data.js` with real files next to the QML):
  `QT_QPA_PLATFORM=offscreen timeout 20 qml6 carousel.qml -- --smoke` → quits via timer;
  `--smoke-select N` → prints `SELECT:<path>`. Wrap in
  `script -qec ...` (pty) or console output is suppressed — same as the wrapper does.
- Live checks need the user's screen: `hyprctl plugin list`, `hyprctl hyprpaper listactive`,
  `hyprctl configerrors`, `~/.cache/xHyprland-wpp/current.txt`.
