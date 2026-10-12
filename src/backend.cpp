#include "backend.hpp"
#include "config.hpp"
#include "exec.hpp"
#include "globals.hpp"
#include "state.hpp"
#include "util.hpp"

#include <chrono>
#include <cstdlib>

bool swwwAlive() {
    try {
        if (!commandExists("swww"))
            return false;
        // timeout keeps a wedged daemon from freezing the compositor thread.
        std::string cmd;
        if (commandExists("timeout"))
            cmd = "timeout 2 swww query >/dev/null 2>&1";
        else
            cmd = "swww query >/dev/null 2>&1";
        int rc = ::system(cmd.c_str());
        return rc == 0;
    } catch (...) {
        return false;
    }
}

std::string effectiveBackend() {
    try {
        std::string b;
        try {
            b = toLower(trim(C_BACKEND ? C_BACKEND->value() : "auto"));
        } catch (...) { b = "auto"; }
        if (b == "swww" || b == "hyprpaper")
            return b;
        // auto: cache the probe so rapid next/prev spam doesn't fork on every press
        static std::string                           cached;
        static std::chrono::steady_clock::time_point when{};
        static bool                                  have = false;
        auto                                         now  = std::chrono::steady_clock::now();
        if (have && now - when < std::chrono::seconds(10) && (cached == "swww" || cached == "hyprpaper"))
            return cached;
        cached = swwwAlive() ? "swww" : "hyprpaper";
        when   = now;
        have   = true;
        return cached;
    } catch (...) {
        return "hyprpaper";
    }
}

namespace {

void applyPhoto(const std::string& path, const std::string& backend) {
    if (backend == "swww") {
        std::string t;
        float       dur = 2.0f;
        int         fps = 60;
        try {
            t   = trim(C_TRANSITION ? C_TRANSITION->value() : "grow");
            dur = C_DURATION ? C_DURATION->value() : 2.0f;
            fps = C_FPS ? C_FPS->value() : 60;
        } catch (...) {}
        if (t.empty())
            t = "grow";
        if (!(dur >= 0.1f && dur <= 30.0f))
            dur = 2.0f;
        if (fps < 1 || fps > 240)
            fps = 60;
        std::string cmd = "swww img " + shellQuote(path) + " --transition-type " + shellQuote(t) + " --transition-duration " +
            std::to_string(dur) + " --transition-fps " + std::to_string(fps) + " >/dev/null 2>&1";
        runDetached(cmd);
    } else {
        std::string fit = validatedFit();
        // New hyprpaper syntax (0.8+): wallpaper "mon,path,fit".
        // Empty mon = fallback for all monitors. Old versions fall back to reload.
        std::string arg     = "," + path + "," + fit;
        std::string argOld  = "," + path;
        std::string cmd     = "hyprctl hyprpaper wallpaper " + shellQuote(arg) + " >/dev/null 2>&1 || hyprctl hyprpaper reload " +
            shellQuote(argOld) + " >/dev/null 2>&1 || hyprctl hyprpaper wallpaper " + shellQuote(argOld) + " >/dev/null 2>&1";
        runDetached(cmd);
    }

    saveCurrent(path);
}

} // namespace

void applyWallpaper(const std::string& path) {
    try {
        std::string backend = effectiveBackend();
        applyPhoto(path, backend);
    } catch (...) {
        try {
            saveCurrent(path);
        } catch (...) {}
    }
}
