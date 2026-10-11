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
# QML-карусель лежит рядом со скриптом
CAROUSEL=""
for cand in "$SCRIPT_DIR/carousel.qml" "$HOME/.config/hypr/scripts/carousel.qml"; do
  if [[ -f "$cand" ]]; then
    CAROUSEL="$cand"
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

# JS-строка для carousel-data.js
js_string() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/ }"
  printf '"%s"' "$s"
}

# --- Единое меню: анимированная карусель (карточки едут и накладываются) ---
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
    printf '];\n'
  } > "$data_file"
  # qml6 глушит console.log в pipe — запускаем под pty через script(1),
  # строки выглядят как "qml: SELECT:/путь".
  raw="$(script -qec "$QMLBIN $CAROUSEL" /dev/null 2>/dev/null | tr -d '\r' || true)"
  chosen="$(printf '%s' "$raw" | grep -E 'SELECT:' | tail -1 || true)"
  [[ -z "$chosen" ]] && exit 0 # Esc / клик мимо = отмена
  path="${chosen#*SELECT:}"
  if [[ -f "$path" ]]; then
    apply "$path"
    exit 0
  fi
  echo "Не смог разобрать выбор: $chosen" >&2
  exit 1

elif command -v wofi >/dev/null 2>&1; then
  # Запасной вариант: сетка карточек без названий.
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
    -theme-str "window {border-radius: 42px; background-color: #0e0e10f7; border: 1px solid #ffffff24;} listview {columns: $COLS; lines: $rows;} element {orientation: vertical; padding: 8px; border-radius: 22px;} element-icon {size: 180px;} element-text {enabled: false;} element selected.normal {background-color: #ffffff29; border: 1px solid #ffffff73; border-radius: 22px;}" || true)"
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
