#include "state.hpp"
#include "util.hpp"

#include <cstdlib>
#include <fstream>

fs::path stateFile() {
    const char* h     = std::getenv("HOME");
    const char* xdg   = std::getenv("XDG_CACHE_HOME");
    std::string cache = (xdg && *xdg) ? xdg : (h ? std::string(h) + "/.cache" : "/tmp");
    fs::path    dir   = fs::path(cache) / "xHyprland-wpp";
    std::error_code ec;
    fs::create_directories(dir, ec);
    return dir / "current.txt";
}

std::string loadCurrent() {
    try {
        std::ifstream f(stateFile());
        if (!f)
            return "";
        std::string line;
        std::getline(f, line);
        return trim(line);
    } catch (...) {
        return "";
    }
}

void saveCurrent(const std::string& p) {
    try {
        std::ofstream f(stateFile(), std::ios::trunc);
        if (f)
            f << p << "\n";
    } catch (...) {}
}
