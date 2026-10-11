#!/usr/bin/env bash
# xHyprland-wpp — wallpaper picker: full-screen carousel, no filenames.
# Triggered by the plugin via `wallswitcher:menu`, can also run standalone.
# Same folder, three groups: Photos / Videos / GIFs.
# In the QML carousel Up/Down switches groups, Left/Right browses.
# The wofi/rofi fallbacks pick a group first (Up/Down), then show its grid.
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

# Same folder, categorized into groups (plugin targets all monitors).
mapfile -t PHOTOS < <(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.tiff' -o -iname '*.tif' -o -iname '*.jxl' -o -iname '*.avif' \) | sort)
mapfile -t GIFS < <(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.gif' \) | sort)
mapfile -t VIDEOS < <(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.avi' -o -iname '*.m4v' -o -iname '*.flv' -o -iname '*.ogv' \) | sort)

if [[ ${#PHOTOS[@]} -eq 0 && ${#GIFS[@]} -eq 0 && ${#VIDEOS[@]} -eq 0 ]]; then
  notify-send "wallswitcher" "No wallpapers in $WALL_DIR" 2>/dev/null || true
  exit 1
fi

# Current wallpaper: the menu opens centered on it (QML initial group + index,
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
# Index of the current wallpaper inside a group array (-1 when unknown/outside folder).
# Usage: group_cur_idx "$cur" "${GROUP_FILES[@]}"
group_cur_idx() {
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

# --- Video first-frame previews (thumbnails) ---
# Videos cannot be decoded by the QML Image element or wofi/rofi icon
# renderers, so every menu path (carousel cards, filmstrip, backdrop,
# wofi/rofi grids) shows a cached JPEG of the first frame instead.
# Cache: ~/.cache/xHyprland-wpp/thumbs/<sha1-of-path>.jpg, regenerated
# when the video is newer than its thumbnail. Needs ffmpegthumbnailer
# (preferred) or ffmpeg; without either, videos fall back to placeholders.
THUMB_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/xHyprland-wpp/thumbs"
mkdir -p "$THUMB_DIR" 2>/dev/null || true
declare -A VIDEO_THUMB=()

thumb_path_for() {
  local src="$1" h=""
  if command -v sha1sum >/dev/null 2>&1; then
    h="$(printf '%s' "$src" | sha1sum 2>/dev/null | cut -d' ' -f1)"
  else
    h="$(printf '%s' "$src" | cksum 2>/dev/null | cut -d' ' -f1)"
  fi
  [[ -z "$h" ]] && return 1
  printf '%s/%s.jpg' "$THUMB_DIR" "$h"
}

make_video_thumb() {
  local src="$1" out="$2"
  [[ -n "$src" && -n "$out" ]] || return 1
  # Fresh thumbnail already cached.
  if [[ -f "$out" && ! "$out" -ot "$src" ]]; then
    return 0
  fi
  if command -v ffmpegthumbnailer >/dev/null 2>&1; then
    if ffmpegthumbnailer -i "$src" -o "$out" -s 512 -q 8 >/dev/null 2>&1; then
      return 0
    fi
  fi
  if command -v ffmpeg >/dev/null 2>&1; then
    # Seek after -i for frame accuracy; fall back to a plain first-frame grab.
    if ffmpeg -y -v error -ss 0.5 -i "$src" -frames:v 1 -q:v 4 -vf "scale=512:-1" "$out" >/dev/null 2>&1; then
      return 0
    fi
    if ffmpeg -y -v error -i "$src" -frames:v 1 -q:v 4 "$out" >/dev/null 2>&1; then
      return 0
    fi
  fi
  rm -f "$out" 2>/dev/null || true
  return 1
}

# Build thumbnails for every video up front (fast: cached hits are a stat call).
# Also covers $cur when it is a video file, so the blurred backdrop can show it.
_build_thumbs_for() {
  local p th
  for p in "$@"; do
    [[ -n "$p" && -f "$p" ]] || continue
    [[ -n "${VIDEO_THUMB[$p]:-}" ]] && continue
    th="$(thumb_path_for "$p" || true)"
    [[ -n "$th" ]] || continue
    if make_video_thumb "$p" "$th"; then
      VIDEO_THUMB["$p"]="$th"
    fi
  done
}
_build_thumbs_for ${VIDEOS[@]+"${VIDEOS[@]}"}
if [[ -n "$cur" && -f "$cur" ]]; then
  case "${cur,,}" in
    *.mp4|*.mkv|*.webm|*.mov|*.avi|*.m4v|*.flv|*.ogv) _build_thumbs_for "$cur";;
  esac
fi
CUR_THUMB=""
if [[ -n "$cur" ]]; then
  CUR_THUMB="${VIDEO_THUMB[$cur]:-}"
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

# JS object for video first-frame previews: { "video": "thumb", ... }
js_previews_map() {
  local first=1
  local k
  printf '{'
  if (( ${#VIDEO_THUMB[@]} > 0 )); then
    for k in "${!VIDEO_THUMB[@]}"; do
      (( first )) && first=0 || printf ', '
      js_string "$k"
      printf ': '
      js_string "${VIDEO_THUMB[$k]}"
    done
  fi
  printf '}'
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
    printf 'var photos = '
    js_array ${PHOTOS[@]+"${PHOTOS[@]}"}
    printf ';\nvar videos = '
    js_array ${VIDEOS[@]+"${VIDEOS[@]}"}
    printf ';\nvar gifs = '
    js_array ${GIFS[@]+"${GIFS[@]}"}
    printf ';\nvar files = '
    if (( ${#PHOTOS[@]} + ${#VIDEOS[@]} + ${#GIFS[@]} > 0 )); then
      mapfile -t _all < <(printf '%s\n' ${PHOTOS[@]+"${PHOTOS[@]}"} ${VIDEOS[@]+"${VIDEOS[@]}"} ${GIFS[@]+"${GIFS[@]}"} | sort)
      js_array ${_all[@]+"${_all[@]}"}
    else
      printf '[]'
    fi
    printf ';\nvar current = '
    js_string "$cur"
    printf ';\nvar videoPreviews = '
    js_previews_map
    printf ';\nvar currentPreview = '
    js_string "$CUR_THUMB"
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
  # Fallback 1: group picker (Up/Down), then a card grid for that group.
  group="$(printf 'Photos (%d)\nVideos (%d)\nGIFs (%d)' "${#PHOTOS[@]}" "${#VIDEOS[@]}" "${#GIFS[@]}" \
    | wofi --show dmenu --prompt "Group" --cache-file /dev/null || true)"
  [[ -z "$group" ]] && exit 0
  case "$group" in
    Photos*) GROUP_FILES=(${PHOTOS[@]+"${PHOTOS[@]}"}); GROUP="Photos"; KIND="photo";;
    Videos*) GROUP_FILES=(${VIDEOS[@]+"${VIDEOS[@]}"}); GROUP="Videos"; KIND="video";;
    GIFs*|Gifs*) GROUP_FILES=(${GIFS[@]+"${GIFS[@]}"}); GROUP="GIFs"; KIND="gif";;
    *) exit 0;;
  esac
  if (( ${#GROUP_FILES[@]} == 0 )); then
    # Empty group: show an empty card equivalent, selecting it cancels.
    printf 'Empty — no files in %s\n' "$GROUP" | wofi --show dmenu --prompt "$GROUP" --cache-file /dev/null >/dev/null || true
    exit 0
  fi
  cur_idx="$(group_cur_idx "$cur" ${GROUP_FILES[@]+"${GROUP_FILES[@]}"})"
  # Card grid. Photos/GIFs are textless (`img:path:text:`); videos show the
  # filename label over their first-frame thumbnail (`img:thumb:text:name`).
  entries=""
  add_entry() {
    local p="$1" img="$p"
    if [[ "$KIND" == "video" && -n "${VIDEO_THUMB[$p]:-}" ]]; then
      img="${VIDEO_THUMB[$p]}"
    fi
    if [[ "$KIND" == "video" ]]; then
      entries+="img:${img}:text:${p##*/}"$'\n'
    else
      entries+="img:${p}:text:"$'\n'
    fi
  }
  if (( cur_idx >= 0 )); then
    add_entry "${GROUP_FILES[$cur_idx]}"
  fi
  for i in "${!GROUP_FILES[@]}"; do
    (( i == cur_idx )) && continue
    add_entry "${GROUP_FILES[$i]}"
  done
  args=(--show dmenu --allow-images --columns "$COLS" --hide-search
        --width 70% --height 60% --cache-file /dev/null
        --define="image_size=$IMG_SIZE" --prompt "$GROUP")
  [[ -n "$STYLE" ]] && args+=(--style "$STYLE")
  chosen="$(printf '%s' "$entries" | wofi "${args[@]}" || true)"
  [[ -z "$chosen" ]] && exit 0
  # chosen = "img:/full/path:text:[label]" → extract the path.
  # Video rows carry the thumbnail as img: — map it back to the video.
  path="${chosen#img:}"
  path="${path%%:text:*}"
  if [[ "$KIND" == "video" ]] && (( ${#VIDEO_THUMB[@]} > 0 )); then
    for _orig in "${!VIDEO_THUMB[@]}"; do
      if [[ "${VIDEO_THUMB[$_orig]}" == "$path" ]]; then
        path="$_orig"
        break
      fi
    done
  fi
  if [[ -f "$path" ]]; then
    apply "$path"
    exit 0
  fi
  echo "Could not parse selection: $chosen" >&2
  exit 1

elif command -v rofi >/dev/null 2>&1; then
  # Fallback 2: same two-step flow via rofi.
  group="$(printf 'Photos (%d)\nVideos (%d)\nGIFs (%d)' "${#PHOTOS[@]}" "${#VIDEOS[@]}" "${#GIFS[@]}" \
    | rofi -dmenu -p "Group" || true)"
  [[ -z "$group" ]] && exit 0
  case "$group" in
    Photos*) GROUP_FILES=(${PHOTOS[@]+"${PHOTOS[@]}"}); GROUP="Photos";;
    Videos*) GROUP_FILES=(${VIDEOS[@]+"${VIDEOS[@]}"}); GROUP="Videos";;
    GIFs*|Gifs*) GROUP_FILES=(${GIFS[@]+"${GIFS[@]}"}); GROUP="GIFs";;
    *) exit 0;;
  esac
  if (( ${#GROUP_FILES[@]} == 0 )); then
    printf 'Empty — no files in %s\n' "$GROUP" | rofi -dmenu -p "$GROUP" >/dev/null || true
    exit 0
  fi
  cur_idx="$(group_cur_idx "$cur" ${GROUP_FILES[@]+"${GROUP_FILES[@]}"})"
  # Nameless cards: entry text is a space, index on output (-format i).
  # Opens pre-selected on the current wallpaper via -selected-row.
  # Videos use their first-frame thumbnail as the icon when available.
  rows=$(( (${#GROUP_FILES[@]} + COLS - 1) / COLS ))
  entries=""
  for f in "${GROUP_FILES[@]}"; do
    _icon="$f"
    if [[ -n "${VIDEO_THUMB[$f]:-}" ]]; then
      _icon="${VIDEO_THUMB[$f]}"
    fi
    entries+=" "$'\x00'"icon"$'\x1f'"${_icon}"$'\n'
  done
  sel_args=()
  (( cur_idx >= 0 )) && sel_args=(-selected-row "$cur_idx")
  idx="$(printf '%s' "$entries" | rofi -dmenu -show-icons -format i -p "$GROUP" "${sel_args[@]}" \
    -theme-str "window {border-radius: 30px; background-color: #08080cf5; border: 1px solid #ffffff59;} listview {columns: $COLS; lines: $rows;} element {orientation: vertical; padding: 9px; border-radius: 22px; background-color: #ffffff0d; border: 1px solid #ffffff17;} element-icon {size: 180px; border-radius: 15px;} element-text {enabled: false;} element selected.normal {background-color: #ffffff2e; border: 1px solid #ffffffbf; border-radius: 22px;}" || true)"
  [[ -z "$idx" ]] && exit 0
  if [[ "$idx" =~ ^[0-9]+$ ]] && (( idx >= 0 && idx < ${#GROUP_FILES[@]} )); then
    apply "${GROUP_FILES[$idx]}"
    exit 0
  fi
  echo "Bad index: $idx" >&2
  exit 1

else
  echo "Need wofi or rofi: sudo pacman -S wofi / rofi" >&2
  notify-send "wallswitcher" "Install wofi or rofi for the menu" 2>/dev/null || true
  exit 1
fi
