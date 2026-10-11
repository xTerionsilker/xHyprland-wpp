# xHyprland-wpp — wallswitcher

C++ плагин для Hyprland: удобная смена обоев из одной папки на все мониторы.

- `wallswitcher:next / prev / random` — листать по кругу
- `wallswitcher:set <путь|имя|индекс>` — поставить конкретные
- `wallswitcher:menu` — rofi/wofi меню **с превью**
- `wallswitcher:current` — показать текущие в нотификации
- Бэкенд **авто**: `swww` если демон запущен, иначе `hyprpaper`

## Состав

```
src/main.cpp            — плагин (dispatchers + конфиг + авто-бэкенд)
src/version.hpp
scripts/wallmenu.sh     — единое меню: QML-карусель, запасной вариант wofi/rofi
carousel/carousel.qml   — анимированная карусель (PathView: карточки едут и накладываются)
carousel/carousel-data.js — список обоев для карусели (генерируется при открытии)
styles/wofi-wall.css    — тема карточек для запасного меню wofi
examples/hyprland.conf.example
Makefile
hyprpm.toml
```

## Установка

### 1. Зависимости

```bash
# Arch
sudo pacman -S hyprland hyprpaper swww rofi-wayland
# или wofi вместо rofi:
sudo pacman -S wofi
```

Нужен ровно один бэкенд в автозапуске: либо `swww-daemon`, либо `hyprpaper`.

### 2. Сборка вручную

```bash
make
hyprctl plugin load "$PWD/wallswitcher.so"
```

Пересборка после обновления Hyprland обязательна (иначе будет `Version mismatch`).

### 3. Через hyprpm

```bash
hyprpm add https://github.com/<you>/xHyprland-wpp
hyprpm enable wallswitcher
```

### 4. Меню-скрипт

Без него `wallswitcher:menu` покажет ошибку:

```bash
mkdir -p ~/.config/hypr/scripts
cp scripts/wallmenu.sh carousel/carousel.qml styles/wofi-wall.css ~/.config/hypr/scripts/
chmod +x ~/.config/hypr/scripts/wallmenu.sh
```

Единое меню — анимированная карусель (`carousel/carousel.qml`, Qt6 `qml6`,
без новых зависимостей): карточки идут друг за другом, `←/→` сдвигают ленту
с анимацией (соседние меньше и уходят под центральную), клик — подсветить,
двойной клик / Enter — поставить, Esc / клик мимо — отмена. Выбор возвращается
в скрипт через `SELECT:` и ставится через плагин. Если `qml6`/`script` нет —
запасной вариант: сетка wofi/rofi без названий.

## Конфиг (`hyprland.conf`)

```ini
plugin:wallswitcher:folder = ~/Pictures/Wallpapers
plugin:wallswitcher:backend = auto
plugin:wallswitcher:fit_mode = cover
plugin:wallswitcher:transition_type = grow
plugin:wallswitcher:transition_duration = 2.0
plugin:wallswitcher:transition_fps = 60
plugin:wallswitcher:recursive = false
plugin:wallswitcher:notify = true
plugin:wallswitcher:menu_command = auto

exec-once = swww-daemon
# или: exec-once = hyprpaper

bind = SUPER, W, wallswitcher:next
bind = SUPER SHIFT, W, wallswitcher:prev
bind = SUPER CTRL, W, wallswitcher:random
bind = SUPER ALT, W, wallswitcher:menu
```

Полный пример: `examples/hyprland.conf.example`.

## Как это работает

- Сканирует папку (`jpg/jpeg/png/webp/bmp/gif/tiff/jxl/avif`), сортирует по имени.
- Состояние (текущие обои) — `~/.cache/xHyprland-wpp/current.txt`, поэтому `next/prev` ходят по кругу даже после рестарта.
- `swww`: `swww img '<файл>' --transition-type ...`
- `hyprpaper` (новые версии): `hyprctl hyprpaper wallpaper ',<файл>,<fit>'`, с fallback на старый `reload` для совместимости.
- Команды выполняются в отдельном потоке, композит не блокируется.
- `menu` запускает `wallmenu.sh` с `WALL_DIR` из конфига: QML-карусель
  (`carousel.qml`), выбор — `SELECT:путь` → `hyprctl dispatch wallswitcher:set`.
  Запасной вариант без `qml6`: сетка wofi (`img:путь:text:` + `wofi-wall.css`)
  или rofi (`icon` + `-format i`).

## Ручные команды

```bash
hyprctl dispatch wallswitcher:next
hyprctl dispatch wallswitcher:prev
hyprctl dispatch wallswitcher:random
hyprctl dispatch wallswitcher:set "/home/user/Pictures/Wallpapers/night.jpg"
hyprctl dispatch wallswitcher:set "night.jpg"
hyprctl dispatch wallswitcher:set 3
hyprctl dispatch wallswitcher:menu
hyprctl dispatch wallswitcher:current
```

## Ограничения (честно)

- Одна папка на все мониторы — так и просили. Разные обои на моники не поддерживаются.
- Это именно нативный `.so` плагин: его надо пересобирать под версию Hyprland тем же компилятором. Если хочешь «поставил и забыл» — скрипт `wallmenu.sh` работает и без плагина.
