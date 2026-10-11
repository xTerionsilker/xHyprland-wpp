#pragma once

#include <string>

// Backend probe (cached 10s) and wallpaper applier. Never throws.
bool        swwwAlive();
std::string effectiveBackend();
void        applyWallpaper(const std::string& path);
