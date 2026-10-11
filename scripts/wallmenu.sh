#!/usr/bin/env bash
# xHyprland-wpp — wallpaper picker: full-screen carousel, no filenames.
# Triggered by the plugin via `wallswitcher:menu`, can also run standalone.
# Env:
#   WALL_DIR      — wallpaper folder (passed by the plugin), else ~/Pictures/Wallpapers
#   WALL_CURRENT  — current wallpaper (passed by the plugin); else read from state file / live backend
#   WALL_COLS     — grid columns for the wofi/rofi fallback (default 3)
#   WALL_IMG_SIZE — preview size in px for wofi (default 192)
set -euo pipefail

WALL_DIR="${WALL_DIR:-$HOME/Pictures/Wallpapers}"
# Expand ~ manually in case WALL_DIR="~/..."
WALL_DIR="${WALL_DIR/#\~/$HOME}"
COLS="${WALL_COLS:-3}"
IMG_SIZE="${WALL_IMG_SIZE:-192}"

if [[ ! -d "$WALL_DIR" ]]; then
  notify-send "wallswitcher" "Folder not found: $WALL_DIR" 2>/dev/null || true
  echo "Folder not found: $WALL_DIR" >&2
  exit 1
fi

# Image list (single folder, no recursion — the plugin targets all monitors)
mapfile -t FILES < <(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.gif' -o -iname '*.tiff' -o -iname '*.tif' -o -iname '*.jxl' -o -iname '*.avif' \) | sort)

if [[ ${#FILES[@]} -eq 0 ]]; then
  notify-send "wallswitcher" "No images in $WALL_DIR" 2>/dev/null || true
  exit 1
fi

# Current wallpaper: the menu opens centered on it (QML initial index,
# wofi first row, rofi selected row) and uses it as the blurred backdrop.
# Priority: WALL_CURRENT (passed by the plugin) > state file > live backend.
cur="${WALL_CURRENT:-}"
if [[ -z "$cur" ]]; then
  state_file="${XDG_CACHE_HOME:-$HOME/.cache}/xHyprland-wpp/current.txt"
  if [[ -f "$state_file" ]]; then
    cur="$(head -n 1 "$state_file" || true)"
  fi
fi
if [[ -z "$cur" ]]; then
  live=""
  if command -v hyprctl >/dev/null 2>&1; then
    live="$(timeout 2 hyprctl hyprpaper listactive 2>/dev/null | grep -oE '/[^ :"]+' | head -n 1 || true)"
  fi
  if [[ -z "$live" ]] && command -v swww >/dev/null 2>&1; then
    live="$(timeout 2 swww query 2>/dev/null | grep -oE '/[^ :"]+' | head -n 1 || true)"
  fi
  cur="$live"
fi
# Index of the current wallpaper inside FILES (-1 when unknown/outside folder).
cur_idx=-1
if [[ -n "$cur" ]]; then
  for i in "${!FILES[@]}"; do
    if [[ "${FILES[$i]}" == "$cur" ]]; then
      cur_idx=$i
      break
    fi
  done
  if (( cur_idx < 0 )); then
    cur_base="${cur##*/}"
    for i in "${!FILES[@]}"; do
      if [[ "${FILES[$i]##*/}" == "$cur_base" ]]; then
        cur_idx=$i
        break
      fi
    done
  fi
fi

# Card CSS lives next to the script
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
STYLE=""
for cand in "$SCRIPT_DIR/wofi-wall.css" "$HOME/.config/hypr/scripts/wofi-wall.css"; do
  if [[ -f "$cand" ]]; then
    STYLE="$cand"
    break
  fi
done
# QML carousel lives next to the script
CAROUSEL=""
for cand in "$SCRIPT_DIR/carousel.qml" "$HOME/.config/hypr/scripts/carousel.qml"; do
  if [[ -f "$cand" ]]; then
    CAROUSEL="$cand"
    break
  fi
done

apply() {
  # Lua config: V2 dispatchers do not resolve via hyprctl dispatch,
  # so try hl.plugin.wallswitcher.set via eval first.
  local esc="${1//\\/\\\\}"
  esc="${esc//\"/\\\"}"
  if hyprctl eval "hl.plugin.wallswitcher.set(\"$esc\")" >/dev/null 2>&1; then
    return 0
  fi
  hyprctl dispatch wallswitcher:set "$1"
}

# JS string for carousel-data.js
js_string() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/ }"
  printf '"%s"' "$s"
}

# --- Unified menu: animated carousel (cards slide and overlap) ---
QMLBIN=""
for q in qml6 qml; do
  if command -v "$q" >/dev/null 2>&1; then
    QMLBIN="$q"
    break
  fi
done
if [[ -n "$CAROUSEL" && -n "$QMLBIN" ]] && command -v script >/dev/null 2>&1; then
  data_file="$(dirname -- "$CAROUSEL")/carousel-data.js"
  {
    printf 'var files = ['
    first=1
    for f in "${FILES[@]}"; do
      (( first )) && first=0 || printf ', '
      js_string "$f"
    done
    printf '];\nvar current = '
    js_string "$cur"
    printf ';\n'
  } > "$data_file"
  # qml6 swallows console.log in a pipe — run under a pty via script(1),
  # lines look like "qml: SELECT:/path".
  raw="$(script -qec "$QMLBIN $CAROUSEL" /dev/null 2>/dev/null | tr -d '\r' || true)"
  chosen="$(printf '%s' "$raw" | grep -E 'SELECT:' | tail -1 || true)"
  [[ -z "$chosen" ]] && exit 0 # Esc / click outside = cancel
  path="${chosen#*SELECT:}"
  if [[ -f "$path" ]]; then
    apply "$path"
    exit 0
  fi
  echo "Could not parse selection: $chosen" >&2
  exit 1

elif command -v wofi >/dev/null 2>&1; then
  # Fallback: card grid without names.
  # Textless cards: `img:path:text:` (empty label), parse selection from the path.
  # wofi has no pre-select option — the current wallpaper goes first so the
  # grid opens highlighted on it (order is otherwise sorted).
  entries=""
  if (( cur_idx >= 0 )); then
    entries+="img:${FILES[$cur_idx]}:text:"$'\n'
  fi
  for i in "${!FILES[@]}"; do
    (( i == cur_idx )) && continue
    entries+="img:${FILES[$i]}:text:"$'\n'
  done
  args=(--show dmenu --allow-images --columns "$COLS" --hide-search
        --width 70% --height 60% --cache-file /dev/null
        --define="image_size=$IMG_SIZE" --prompt "")
  [[ -n "$STYLE" ]] && args+=(--style "$STYLE")
  chosen="$(printf '%s' "$entries" | wofi "${args[@]}" || true)"
  [[ -z "$chosen" ]] && exit 0
  # chosen = "img:/full/path:text:" → extract the path
  path="${chosen#img:}"
  path="${path%%:text:*}"
  if [[ -f "$path" ]]; then
    apply "$path"
    exit 0
  fi
  echo "Could not parse selection: $chosen" >&2
  exit 1

elif command -v rofi >/dev/null 2>&1; then
  # Nameless cards: entry text is a space, index on output (-format i).
  # Opens pre-selected on the current wallpaper via -selected-row.
  rows=$(( (${#FILES[@]} + COLS - 1) / COLS ))
  entries=""
  for f in "${FILES[@]}"; do
    entries+=" "$'\x00'"icon"$'\x1f'"${f}"$'\n'
  done
  sel_args=()
  (( cur_idx >= 0 )) && sel_args=(-selected-row "$cur_idx")
  idx="$(printf '%s' "$entries" | rofi -dmenu -show-icons -format i -p " " "${sel_args[@]}" \
    -theme-str "window {border-radius: 30px; background-color: #08080cf5; border: 1px solid #ffffff59;} listview {columns: $COLS; lines: $rows;} element {orientation: vertical; padding: 9px; border-radius: 22px; background-color: #ffffff0d; border: 1px solid #ffffff17;} element-icon {size: 180px; border-radius: 15px;} element-text {enabled: false;} element selected.normal {background-color: #ffffff2e; border: 1px solid #ffffffbf; border-radius: 22px;}" || true)"
  [[ -z "$idx" ]] && exit 0
  if [[ "$idx" =~ ^[0-9]+$ ]] && (( idx >= 0 && idx < ${#FILES[@]} )); then
    apply "${FILES[$idx]}"
    exit 0
  fi
  echo "Bad index: $idx" >&2
  exit 1

else
  echo "Need wofi or rofi: sudo pacman -S wofi / rofi" >&2
  notify-send "wallswitcher" "Install wofi or rofi for the menu" 2>/dev/null || true
  exit 1
fi
