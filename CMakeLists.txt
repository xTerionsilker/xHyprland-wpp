cmake_minimum_required(VERSION 3.27)

project(xHyprland-wpp
    DESCRIPTION "Wallpaper plugin for Hyprland"
    LANGUAGES CXX
)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(PkgConfig REQUIRED)
pkg_check_modules(HYPRLAND REQUIRED IMPORTED_TARGET
    pixman-1 libdrm hyprland pangocairo libinput libudev wayland-server xkbcommon
)

add_library(xHyprland-wpp SHARED
    src/main.cpp
)

target_link_libraries(xHyprland-wpp PRIVATE PkgConfig::HYPRLAND)

# Hyprland plugins must not use GNU unique objects with GCC
if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    target_compile_options(xHyprland-wpp PRIVATE --no-gnu-unique)
endif()

target_compile_options(xHyprland-wpp PRIVATE -fPIC -shared -fdiagnostics-color=always)

set_target_properties(xHyprland-wpp PROPERTIES
    PREFIX ""
    SUFFIX ".so"
)
