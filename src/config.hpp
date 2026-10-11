#pragma once

#include <string>

// Config accessors with null-handle guards (config may not be ready yet).
std::string cfgFolder();
std::string validatedFit();
// mpvpaper -o options for video/gif playback (dashless, e.g. "no-audio loop").
std::string cfgMpvOpts();
