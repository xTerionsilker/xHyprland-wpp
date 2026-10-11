# xHyprland-wpp

Hyprland plugin (wallpaper). Голая структура на C++.

## Структура

```
xHyprland-wpp/
├── src/
│   ├── main.cpp      # PLUGIN_INIT / PLUGIN_EXIT / PLUGIN_API_VERSION
│   └── globals.hpp   # общий PHANDLE
├── Makefile          # основной способ сборки (hyprpm тоже его использует)
├── CMakeLists.txt    # альтернативная сборка через CMake
├── hyprpm.toml       # манифест для `hyprpm`
└── README.md
```

## Требования

- Hyprland с headers (`make pluginenv` в репозитории Hyprland, либо пакет с headers)
- `g++` (GCC 12+, Clang для сборки не рекомендуется — ругается на хуки)
- `pkg-config` и зависимости Hyprland: `pixman-1 libdrm hyprland pangocairo libinput libudev wayland-server xkbcommon`

## Сборка

```bash
# вариант 1: make
make

# вариант 2: cmake
cmake -B build && cmake --build build
```

На выходе: `xHyprland-wpp.so` (make) или `build/xHyprland-wpp.so` (cmake).

## Загрузка / выгрузка

```bash
hyprctl plugin load $PWD/xHyprland-wpp.so
hyprctl plugin unload $PWD/xHyprland-wpp.so
```

Через hyprpm (после пуша в git):

```bash
hyprpm add https://github.com/<user>/xHyprland-wpp
hyprpm enable xHyprland-wpp
```

## Разработка

Тестируй во вложенной сессии Hyprland (запусти `Hyprland` из уже запущенного Hyprland),
чтобы краш плагина не ронял основную сессию.
