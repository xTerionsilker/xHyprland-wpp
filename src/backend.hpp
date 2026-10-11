#pragma once

#include <string>

// Backend probes (cached 10s for swww) and wallpaper applier. Never throws.
// Photos go to swww/hyprpaper, videos + gifs go to mpvpaper (gif falls back
// to a static image when mpvpaper is missing).
bool        swwwAlive();
bool        mpvpaperAvailable();
std::string effectiveBackend();
void        applyWallpaper(const std::string& path);
