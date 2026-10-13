#pragma once

#include <string>

// Backend probes (cached 10s for swww) and wallpaper applier. Never throws.
// Photos go to swww/hyprpaper.
bool        swwwAlive();
std::string effectiveBackend();
void        applyWallpaper(const std::string& path);
// Re-apply the last saved wallpaper to hyprpaper.conf + Noctalia on plugin load.
// No-op if no wallpaper has been saved yet. Never throws.
void        reapplyCurrentWallpaper();
