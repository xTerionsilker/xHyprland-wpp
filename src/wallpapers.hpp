#pragma once

#include <filesystem>
#include <string>
#include <vector>

namespace fs = std::filesystem;

// Grouped scan of the configured folder (honors `recursive`).
// Photos: jpg/jpeg/png/webp/bmp/tiff/tif/jxl/avif
// Videos: mp4/mkv/webm/mov/avi/m4v/flv/ogv (played via mpvpaper)
// GIFs:   gif (played via mpvpaper, static fallback via image backend)
struct GroupedWallpapers {
    std::vector<std::string> photos;
    std::vector<std::string> videos;
    std::vector<std::string> gifs;
    std::vector<std::string> all; // sorted union of the three groups
};

GroupedWallpapers listGrouped();
// Sorted union of all groups (photos + videos + gifs).
std::vector<std::string> listWallpapers();
std::vector<std::string> listPhotos();
std::vector<std::string> listVideos();
std::vector<std::string> listGifs();
// Index of p in v, with basename fallback. -1 when missing.
int indexOf(const std::vector<std::string>& v, const std::string& p);
