#pragma once

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/config/values/ConfigValues.hpp>
#include <hyprland/src/helpers/memory/Memory.hpp>

// Shared plugin state. Defined in globals.cpp, cleared on PLUGIN_EXIT.
extern HANDLE PHANDLE;
extern bool   G_EXITING;

// Config handles, registered in PLUGIN_INIT.
extern SP<Config::Values::CStringValue> C_FOLDER;     // wallpaper folder
extern SP<Config::Values::CStringValue> C_BACKEND;    // auto | swww | hyprpaper
extern SP<Config::Values::CStringValue> C_FIT;        // cover | contain | tile | fill
extern SP<Config::Values::CStringValue> C_TRANSITION; // swww --transition-type
extern SP<Config::Values::CFloatValue>  C_DURATION;   // swww --transition-duration
extern SP<Config::Values::CIntValue>    C_FPS;        // swww --transition-fps
extern SP<Config::Values::CBoolValue>   C_RECURSIVE;  // scan subfolders
extern SP<Config::Values::CBoolValue>   C_NOTIFY;     // show notifications
extern SP<Config::Values::CStringValue> C_MENU_CMD;   // auto | custom shell command
extern SP<Config::Values::CStringValue> C_MPV_OPTS;   // mpvpaper -o options for video/gif
