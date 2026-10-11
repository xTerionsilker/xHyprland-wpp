#pragma once

#include <hyprland/src/plugins/PluginAPI.hpp>

#include <string>

// Crash-proof dispatcher entry points (registered as wallswitcher:*).
SDispatchResult onNext(std::string arg);
SDispatchResult onPrev(std::string arg);
SDispatchResult onRandom(std::string arg);
SDispatchResult onSet(std::string arg);
SDispatchResult onCurrent(std::string arg);
SDispatchResult onInfo(std::string arg);
SDispatchResult onMenu(std::string arg);
