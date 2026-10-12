#include "state.hpp"
#include "util.hpp"

#include <cstdlib>
#include <fstream>
#include <unistd.h>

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
        fs::path target = stateFile();
        fs::path tmp    = target;
        tmp += ".tmp." + std::to_string(::getpid());
        {
            std::ofstream f(tmp, std::ios::trunc);
            if (!f)
                return;
            f << p << "\n";
            f.flush();
        }
        std::error_code ec;
        fs::rename(tmp, target, ec);
        if (ec)
            fs::remove(tmp, ec);
    } catch (...) {}
}
