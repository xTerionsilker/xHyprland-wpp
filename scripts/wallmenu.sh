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
# Drop trailing slash (except root) so group keys compute correctly.
if [[ "$WALL_DIR" != "/" ]]; then
  WALL_DIR="${WALL_DIR%/}"
fi
WALL_RECURSIVE="${WALL_RECURSIVE:-0}"
COLS="${WALL_COLS:-3}"
IMG_SIZE="${WALL_IMG_SIZE:-192}"

if [[ ! -d "$WALL_DIR" ]]; then
  notify-send "wallswitcher" "Folder not found: $WALL_DIR" 2>/dev/null || true
  echo "Folder not found: $WALL_DIR" >&2
  exit 1
fi

# Supported still photo formats (honors recursive scanning if configured).
# Group sort: one flat list (no separators) ordered by subfolder name,
# then filename. Root-level files come first. Field separator is \x1f
# (filenames containing a newline stay unsupported, as before).
depth_args=()
if [[ "$WALL_RECURSIVE" != "1" && "$WALL_RECURSIVE" != "true" ]]; then
  depth_args=(-maxdepth 1)
fi
mapfile -t WALLPAPERS < <(find -L "$WALL_DIR" "${depth_args[@]}" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.tiff' -o -iname '*.tif' -o -iname '*.jxl' -o -iname '*.avif' \) -print0 \
  | while IFS= read -r -d '' f; do
      rel="${f#$WALL_DIR/}"
      if [[ "$rel" == */* ]]; then
        printf '%s\x1f%s\x1f%s\n' "${rel%/*}" "${rel##*/}" "$f"
      else
        printf '\x1f%s\x1f%s\n' "$rel" "$f"
      fi
    done \
  | LC_COLLATE=C sort -t $'\x1f' -k1,1 -k2,2 \
  | cut -d $'\x1f' -f3-)

if [[ ${#WALLPAPERS[@]} -eq 0 ]]; then
  notify-send "wallswitcher" "No wallpapers in $WALL_DIR" 2>/dev/null || true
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
    live="$(timeout 2 hyprctl hyprpaper listactive 2>/dev/null | sed -n 's/^[^:]*: //p' | head -n 1 || true)"
  fi
  if [[ -z "$live" ]] && command -v swww >/dev/null 2>&1; then
    live="$(timeout 2 swww query 2>/dev/null | sed -n 's/.*: //p' | head -n 1 || true)"
  fi
  cur="$live"
fi

# Index of the current wallpaper inside the array (-1 when unknown/outside folder).
wall_cur_idx() {
  local needle="$1"
  shift
  local arr=("$@")
  local i
  if [[ -n "$needle" ]]; then
    for i in "${!arr[@]}"; do
      if [[ "${arr[$i]}" == "$needle" ]]; then
        printf '%s' "$i"
        return 0
      fi
    done
    local base="${needle##*/}"
    for i in "${!arr[@]}"; do
      if [[ "${arr[$i]##*/}" == "$base" ]]; then
        printf '%s' "$i"
        return 0
      fi
    done
  fi
  printf '%s' "-1"
}

# Card CSS lives next to the script
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
STYLE=""
for cand in "$SCRIPT_DIR/wofi-wall.css" "$SCRIPT_DIR/../styles/wofi-wall.css" "$HOME/.config/hypr/scripts/wofi-wall.css"; do
  if [[ -f "$cand" ]]; then
    STYLE="$cand"
    break
  fi
done

# QML carousel lives next to the script
CAROUSEL=""
for cand in "$SCRIPT_DIR/carousel.qml" "$SCRIPT_DIR/../carousel/carousel.qml" "$HOME/.config/hypr/scripts/carousel.qml"; do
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

# JS array for carousel-data.js: js_array "${ARR[@]}"
js_array() {
  local first=1
  local f
  printf '['
  for f in "$@"; do
    (( first )) && first=0 || printf ', '
    js_string "$f"
  done
  printf ']'
}

# --- Unified menu: animated carousel (cards slide and overlap) ---
QMLBIN=""
if command -v qml6 >/dev/null 2>&1; then
  QMLBIN="qml6"
elif command -v qml >/dev/null 2>&1; then
  # Only use 'qml' if it is Qt6 (unversioned imports require Qt6)
  if qml --version 2>&1 | grep -qE 'Runtime 6\.'; then
    QMLBIN="qml"
  fi
fi

if [[ -n "$CAROUSEL" && -n "$QMLBIN" ]] && command -v script >/dev/null 2>&1; then
  data_file="$(dirname -- "$CAROUSEL")/carousel-data.js"
  {
    printf 'var files = '
    js_array ${WALLPAPERS[@]+"${WALLPAPERS[@]}"}
    printf ';\nvar current = '
    js_string "$cur"
    printf ';\nvar folder = '
    js_string "$WALL_DIR"
    printf ';\nvar items = ['
    first_item=1
    for f in ${WALLPAPERS[@]+"${WALLPAPERS[@]}"}; do
      rel="${f#$WALL_DIR/}"
      if [[ "$rel" == */* ]]; then
        grp="${rel%/*}"
      else
        grp=""
      fi
      (( first_item )) && first_item=0 || printf ', '
      printf '{path: '
      js_string "$f"
      printf ', group: '
      js_string "$grp"
      printf '}'
    done
    printf '];\n'
  } > "$data_file"
  # qml6 swallows console.log in a pipe — run under a pty via script(1),
  # lines look like "qml: SELECT:/path".
  raw="$(script -qec "$QMLBIN \"$CAROUSEL\"" /dev/null 2>/dev/null | tr -d '\r' || true)"
  if [[ "$raw" =~ SELECT: ]]; then
    chosen="$(printf '%s' "$raw" | grep -E 'SELECT:' | tail -1 || true)"
    path="${chosen#*SELECT:}"
    if [[ -f "$path" ]]; then
      apply "$path"
      exit 0
    fi
    echo "Could not parse selection: $chosen" >&2
    exit 1
  elif [[ "$raw" =~ CANCEL ]]; then
    exit 0 # Esc / click outside = cancel
  fi
  # If qml6 crashed or failed to run, fall through to wofi/rofi!
fi

if command -v wofi >/dev/null 2>&1; then
  # Fallback 1: wofi card grid.
  cur_idx="$(wall_cur_idx "$cur" ${WALLPAPERS[@]+"${WALLPAPERS[@]}"})"
  entries=""
  add_entry() {
    local p="$1"
    entries+="img:${p}:text:"$'\n'
  }
  if (( cur_idx >= 0 )); then
    add_entry "${WALLPAPERS[$cur_idx]}"
  fi
  for i in "${!WALLPAPERS[@]}"; do
    (( i == cur_idx )) && continue
    add_entry "${WALLPAPERS[$i]}"
  done
  args=(--show dmenu --allow-images --columns "$COLS" --hide-search
        --width 70% --height 60% --cache-file /dev/null
        --define="image_size=$IMG_SIZE" --prompt "Wallpapers")
  [[ -n "$STYLE" ]] && args+=(--style "$STYLE")
  chosen="$(printf '%s' "$entries" | wofi "${args[@]}" || true)"
  [[ -z "$chosen" ]] && exit 0
  path="${chosen#img:}"
  path="${path%%:text:*}"
  if [[ -f "$path" ]]; then
    apply "$path"
    exit 0
  fi
  echo "Could not parse selection: $chosen" >&2
  exit 1

elif command -v rofi >/dev/null 2>&1; then
  # Fallback 2: rofi card grid.
  cur_idx="$(wall_cur_idx "$cur" ${WALLPAPERS[@]+"${WALLPAPERS[@]}"})"
  rows=$(( (${#WALLPAPERS[@]} + COLS - 1) / COLS ))
  entries=""
  for f in "${WALLPAPERS[@]}"; do
    entries+=" "$'\x00'"icon"$'\x1f'"${f}"$'\n'
  done
  sel_args=()
  (( cur_idx >= 0 )) && sel_args=(-selected-row "$cur_idx")
  idx="$(printf '%s' "$entries" | rofi -dmenu -show-icons -format i -p "Wallpapers" "${sel_args[@]}" \
    -theme-str "window {border-radius: 14px; background-color: #0d0000f5; border: 2px solid #ef444472;} listview {columns: $COLS; lines: $rows;} element {orientation: vertical; padding: 8px; border-radius: 10px; background-color: #ef44440f; border: 1px solid #ef44442e;} element-icon {size: 180px; border-radius: 8px;} element-text {enabled: false;} element selected.normal {background-color: #b91c1c; border: 1px solid #fecaca; border-radius: 10px;}" || true)"
  [[ -z "$idx" ]] && exit 0
  if [[ "$idx" =~ ^[0-9]+$ ]] && (( idx >= 0 && idx < ${#WALLPAPERS[@]} )); then
    apply "${WALLPAPERS[$idx]}"
    exit 0
  fi
  echo "Bad index: $idx" >&2
  exit 1

else
  echo "Need wofi or rofi: sudo pacman -S wofi / rofi" >&2
  notify-send "wallswitcher" "Install wofi or rofi for the menu" 2>/dev/null || true
  exit 1
fi
