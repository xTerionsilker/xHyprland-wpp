#include "config.hpp"
#include "globals.hpp"
#include "util.hpp"

std::string cfgFolder() {
    try {
        if (C_FOLDER)
            return C_FOLDER->value();
    } catch (...) {}
    return "~/Pictures/Wallpapers";
}

std::string validatedFit() {
    try {
        std::string fit = toLower(trim(C_FIT ? C_FIT->value() : "cover"));
        if (fit == "cover" || fit == "contain" || fit == "tile" || fit == "fill")
            return fit;
    } catch (...) {}
    return "cover";
}
