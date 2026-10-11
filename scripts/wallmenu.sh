#!/usr/bin/env bash
# xHyprland-wpp — меню выбора обоев: сетка карточек-превью БЕЗ названий файлов.
# Вызывается плагином через `wallswitcher:menu`, но можно запускать и вручную.
# Env:
#   WALL_DIR      — папка с обоями (передаёт плагин), иначе ~/Pictures/Wallpapers
#   WALL_COLS     — колонок в сетке (по умолчанию 3)
#   WALL_IMG_SIZE — размер превью в px для wofi (по умолчанию 192)
set -euo pipefail

WALL_DIR="${WALL_DIR:-$HOME/Pictures/Wallpapers}"
# Раскрыть ~ вручную на случай WALL_DIR="~/..."
WALL_DIR="${WALL_DIR/#\~/$HOME}"
COLS="${WALL_COLS:-3}"
IMG_SIZE="${WALL_IMG_SIZE:-192}"

if [[ ! -d "$WALL_DIR" ]]; then
  notify-send "wallswitcher" "Папка не найдена: $WALL_DIR" 2>/dev/null || true
  echo "Папка не найдена: $WALL_DIR" >&2
  exit 1
fi

# Список картинок (одна папка, без рекурсии — как настроен плагин для всех мониторов)
mapfile -t FILES < <(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.gif' -o -iname '*.tiff' -o -iname '*.tif' -o -iname '*.jxl' -o -iname '*.avif' \) | sort)

if [[ ${#FILES[@]} -eq 0 ]]; then
  notify-send "wallswitcher" "В $WALL_DIR нет картинок" 2>/dev/null || true
  exit 1
fi

# CSS с карточками лежит рядом со скриптом
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
STYLE=""
for cand in "$SCRIPT_DIR/wofi-wall.css" "$HOME/.config/hypr/scripts/wofi-wall.css"; do
  if [[ -f "$cand" ]]; then
    STYLE="$cand"
    break
  fi
done

apply() {
  # Lua-конфиг: V2-диспетчеры не резолвятся через hyprctl dispatch,
  # поэтому сначала пробуем hl.plugin.wallswitcher.set через eval.
  local esc="${1//\\/\\\\}"
  esc="${esc//\"/\\\"}"
  if hyprctl eval "hl.plugin.wallswitcher.set(\"$esc\")" >/dev/null 2>&1; then
    return 0
  fi
  hyprctl dispatch wallswitcher:set "$1"
}

if command -v wofi >/dev/null 2>&1; then
  # Карточки без текста: `img:путь:text:` (пустой label), выбор парсим из пути.
  entries=""
  for f in "${FILES[@]}"; do
    entries+="img:${f}:text:"$'\n'
  done
  args=(--show dmenu --allow-images --columns "$COLS" --hide-search
        --width 70% --height 60% --cache-file /dev/null
        --define="image_size=$IMG_SIZE" --prompt "")
  [[ -n "$STYLE" ]] && args+=(--style "$STYLE")
  chosen="$(printf '%s' "$entries" | wofi "${args[@]}" || true)"
  [[ -z "$chosen" ]] && exit 0
  # chosen = "img:/полный/путь:text:" → достаём путь
  path="${chosen#img:}"
  path="${path%%:text:*}"
  if [[ -f "$path" ]]; then
    apply "$path"
    exit 0
  fi
  echo "Не смог разобрать выбор: $chosen" >&2
  exit 1

elif command -v rofi >/dev/null 2>&1; then
  # Карточки без названий: текст записи — пробел, на выходе индекс (-format i).
  rows=$(( (${#FILES[@]} + COLS - 1) / COLS ))
  entries=""
  for f in "${FILES[@]}"; do
    entries+=" "$'\x00'"icon"$'\x1f'"${f}"$'\n'
  done
  idx="$(printf '%s' "$entries" | rofi -dmenu -show-icons -format i -p " " \
    -theme-str "listview {columns: $COLS; lines: $rows;} element {orientation: vertical; padding: 8px;} element-icon {size: 180px;} element-text {enabled: false;}" || true)"
  [[ -z "$idx" ]] && exit 0
  if [[ "$idx" =~ ^[0-9]+$ ]] && (( idx >= 0 && idx < ${#FILES[@]} )); then
    apply "${FILES[$idx]}"
    exit 0
  fi
  echo "Неверный индекс: $idx" >&2
  exit 1

else
  echo "Нужен wofi или rofi: sudo pacman -S wofi / rofi" >&2
  notify-send "wallswitcher" "Установи wofi или rofi для меню" 2>/dev/null || true
  exit 1
fi
