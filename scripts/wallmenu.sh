#!/usr/bin/env bash
# xHyprland-wpp — меню выбора обоев с превью (rofi / wofi)
# Вызывается плагином через `wallswitcher:menu`, но можно запускать и вручную.
# Env: WALL_DIR (передаёт плагин), иначе ~/Pictures/Wallpapers
set -euo pipefail

WALL_DIR="${WALL_DIR:-$HOME/Pictures/Wallpapers}"
# Раскрыть ~ вручную на случай WALL_DIR="~/..."
WALL_DIR="${WALL_DIR/#\~/$HOME}"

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

if command -v rofi >/dev/null 2>&1; then
  # rofi: basename + иконка-превью через \0icon\x1f
  entries=""
  for f in "${FILES[@]}"; do
    base="$(basename "$f")"
    entries+="${base}"$'\x00'"icon"$'\x1f'"${f}"$'\n'
  done
  chosen="$(printf '%s' "$entries" | rofi -dmenu -i -show-icons -p "Wallpaper" -theme-str 'element-icon{size:64px;}' || true)"
  # rofi возвращает только basename — найти полный путь
  [[ -z "$chosen" ]] && exit 0
  for f in "${FILES[@]}"; do
    if [[ "$(basename "$f")" == "$chosen" ]]; then
      apply "$f"
      exit 0
    fi
  done
  echo "Не найдено: $chosen" >&2
  exit 1

elif command -v wofi >/dev/null 2>&1; then
  # wofi с картинками: формат img:/path:text:name
  entries=""
  for f in "${FILES[@]}"; do
    base="$(basename "$f")"
    entries+="img:${f}:text:${base}"$'\n'
  done
  chosen="$(printf '%s' "$entries" | wofi --show dmenu --allow-images -p "Wallpaper" || true)"
  [[ -z "$chosen" ]] && exit 0
  # wofi возвращает исходную строку — вытащить text: / img:
  name="${chosen##*:text:}"
  [[ "$name" == "$chosen" ]] && name="$chosen"
  for f in "${FILES[@]}"; do
    if [[ "$(basename "$f")" == "$name" ]] || [[ "$f" == "$chosen" ]] || [[ "img:${f}:text:$(basename "$f")" == "$chosen" ]]; then
      apply "$f"
      exit 0
    fi
  done
  # fallback: если wofi вернул просто имя
  if [[ -f "$WALL_DIR/$chosen" ]]; then
    apply "$WALL_DIR/$chosen"
    exit 0
  fi
  echo "Не найдено: $chosen" >&2
  exit 1

else
  echo "Нужен rofi или wofi: sudo pacman -S rofi-wayland / wofi" >&2
  notify-send "wallswitcher" "Установи rofi или wofi для меню" 2>/dev/null || true
  exit 1
fi
