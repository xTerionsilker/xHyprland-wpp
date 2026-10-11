#pragma once

#include <filesystem>
#include <string>
#include <vector>

namespace fs = std::filesystem;

// Sorted image list from the configured folder (honors `recursive`).
std::vector<std::string> listWallpapers();
// Index of p in v, with basename fallback. -1 when missing.
int indexOf(const std::vector<std::string>& v, const std::string& p);
