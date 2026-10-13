#include "backend.hpp"
#include "config.hpp"
#include "exec.hpp"
#include "globals.hpp"
#include "state.hpp"
#include "util.hpp"

#include <chrono>
#include <cstdlib>
#include <fstream>

bool swwwAlive() {
    try {
        if (!commandExists("swww"))
            return false;
        // timeout keeps a wedged daemon from freezing the compositor thread.
        // 0.5s is generous for a local IPC query while keeping any freeze sub-second.
        std::string cmd;
        if (commandExists("timeout"))
            cmd = "timeout 0.5 swww query >/dev/null 2>&1";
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

// Update hyprpaper.conf so that hyprpaper re-applies the wallpaper automatically
// when it recreates its output surface after a DPMS wake or monitor reconnect.
// We rewrite the whole file: preserve splash/ipc lines, replace preload+wallpaper entries.
static void updateHyprpaperConf(const std::string& path, const std::string& fit) {
    try {
        const char* h = std::getenv("HOME");
        if (!h)
            return;
        fs::path confPath = fs::path(h) / ".config" / "hypr" / "hyprpaper.conf";
        std::error_code ec;
        fs::create_directories(confPath.parent_path(), ec);

        // Read existing file, preserve non-wallpaper directives (splash, ipc, etc.)
        std::vector<std::string> kept;
        try {
            std::ifstream in(confPath);
            std::string   line;
            while (std::getline(in, line)) {
                std::string low = toLower(trim(line));
                if (low.rfind("preload", 0) == 0 || low.rfind("wallpaper", 0) == 0)
                    continue;
                kept.push_back(line);
            }
        } catch (...) {}

        // Write back: preserved lines + current preload + wallpaper fallback with fit mode
        fs::path      tmp = confPath;
        tmp += ".tmp." + std::to_string(::getpid());
        std::ofstream out(tmp, std::ios::trunc);
        if (!out)
            return;
        for (auto& l : kept)
            out << l << "\n";
        out << "preload = " << path << "\n";
        out << "wallpaper = ," << path << "," << fit << "\n";
        out.flush();
        out.close();
        fs::rename(tmp, confPath, ec);
        if (ec)
            fs::remove(tmp, ec);
    } catch (...) {}
}

// Notify Noctalia about the new wallpaper so its lock screen shows the right image.
// noctalia msg wallpaper-set <path> is fire-and-forget; missing binary is silently ignored.
static void syncNoctalia(const std::string& path) {
    try {
        if (!commandExists("noctalia"))
            return;
        std::string cmd = "noctalia msg wallpaper-set " + shellQuote(path) + " >/dev/null 2>&1";
        runDetached(cmd);
    } catch (...) {}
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
        std::string arg    = "," + path + "," + fit;
        std::string argOld = "," + path;
        std::string cmd    = "hyprctl hyprpaper wallpaper " + shellQuote(arg) + " >/dev/null 2>&1 || hyprctl hyprpaper reload " +
            shellQuote(argOld) + " >/dev/null 2>&1 || hyprctl hyprpaper wallpaper " + shellQuote(argOld) + " >/dev/null 2>&1";
        runDetached(cmd);
        // Keep hyprpaper.conf in sync so the wallpaper survives DPMS wake /
        // monitor reconnect (hyprpaper re-reads the conf when it recreates the output surface).
        updateHyprpaperConf(path, fit);
    }

    saveCurrent(path);
    // Keep Noctalia's internal wallpaper pointer in sync so the lock screen
    // shows the correct image instead of a stale/missing path.
    syncNoctalia(path);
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

void reapplyCurrentWallpaper() {
    try {
        std::string cur = loadCurrent();
        if (cur.empty())
            return;
        std::error_code ec;
        if (!fs::exists(cur, ec))
            return;
        // Sync metadata sinks only; don't re-send the full IPC wallpaper command
        // (hyprpaper is already showing it — sending again would restart the transition).
        const char* h = std::getenv("HOME");
        fs::path confPath = h ? (fs::path(h) / ".config" / "hypr" / "hyprpaper.conf") : "";
        if (effectiveBackend() == "hyprpaper" || (!confPath.empty() && fs::exists(confPath, ec)))
            updateHyprpaperConf(cur, validatedFit());
        syncNoctalia(cur);
    } catch (...) {}
}
