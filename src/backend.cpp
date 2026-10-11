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
        // timeout(1) keeps a wedged daemon from freezing the compositor thread.
        int rc = ::system("command -v timeout >/dev/null 2>&1 && timeout 2 swww query >/dev/null 2>&1 || swww query >/dev/null 2>&1");
        return rc == 0;
    } catch (...) {
        return false;
    }
}

bool mpvpaperAvailable() {
    // Fork-free: system() exit codes are unreliable inside the compositor
    // (its SIGCHLD handler reaps our short-lived children first).
    try {
        return commandExists("mpvpaper");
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

// mpvpaper draws above the image backend on all outputs ("*").
// Player tracking: launched under setsid (its own process group, recorded in
// a pidfile) so stopping kills the mpv child too. Plain `pkill -x` with
// SIGTERM does NOT stop mpvpaper (it catches SIGTERM), so KILL is used.
std::string playerPidFile() {
    try {
        fs::path dir = stateFile().parent_path();
        std::error_code ec;
        fs::create_directories(dir, ec);
        return (dir / "mpvpaper.pid").string();
    } catch (...) {
        return "/tmp/xHyprland-wpp-mpvpaper.pid";
    }
}

// Shell snippet: stop OUR previous player (or sweep strays). Must stay in the
// same shell line as the launch that follows it, so stop always precedes start.
std::string stopPlayerSnippet() {
    std::string pidf = playerPidFile();
    // $WPP_PID holds the recorded pgid leader; group-kill takes mpvpaper + mpv.
    return "WPP_PID=" + shellQuote(pidf) +
        "; if [ -f \"$WPP_PID\" ]; then WPP_R=$(cat \"$WPP_PID\" 2>/dev/null);"
        " [ -n \"$WPP_R\" ] && kill -KILL -- -$WPP_R >/dev/null 2>&1;"
        " rm -f \"$WPP_PID\";"
        " else pkill -KILL -x mpvpaper >/dev/null 2>&1; fi; ";
}

// Kill the previous instance first so switches never stack players.
void applyAnimated(const std::string& path, const std::string& kind) {
    std::string opts = cfgMpvOpts();
    if (opts.empty())
        opts = "no-audio loop";
    std::string pidf = playerPidFile();
    std::string cmd  = stopPlayerSnippet() + "setsid nohup mpvpaper -o " + shellQuote(opts) + " '*' " + shellQuote(path) +
        " >/dev/null 2>&1 < /dev/null & echo $! > " + shellQuote(pidf);
    runDetached(cmd);
    saveCurrent(path);
    notify(baseName(path) + " (" + kind + " via mpvpaper)");
}

void applyPhoto(const std::string& path, const std::string& backend) {
    // Stop any running video/gif player so the still shows through.
    const std::string stop = stopPlayerSnippet();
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
        std::string cmd = stop + "swww img " + shellQuote(path) + " --transition-type " + shellQuote(t) + " --transition-duration " +
            std::to_string(dur) + " --transition-fps " + std::to_string(fps) + " >/dev/null 2>&1";
        runDetached(cmd);
    } else {
        std::string fit = validatedFit();
        // New hyprpaper syntax (0.8+): wallpaper "mon,path,fit".
        // Empty mon = fallback for all monitors. Old versions fall back to reload.
        std::string arg     = "," + path + "," + fit;
        std::string argOld  = "," + path;
        std::string cmd     = stop + "hyprctl hyprpaper wallpaper " + shellQuote(arg) + " >/dev/null 2>&1 || hyprctl hyprpaper reload " +
            shellQuote(argOld) + " >/dev/null 2>&1 || hyprctl hyprpaper wallpaper " + shellQuote(argOld) + " >/dev/null 2>&1";
        runDetached(cmd);
    }

    saveCurrent(path);
}

// Static fallback for GIFs when mpvpaper is missing: first frame via image backend.
void applyGifStatic(const std::string& path, const std::string& backend) {
    applyPhoto(path, backend);
    notify(baseName(path) + " (gif static: install mpvpaper for animation)");
}

} // namespace

void applyWallpaper(const std::string& path) {
    try {
        std::string kind    = mediaKind(path);
        std::string backend = effectiveBackend();

        if (kind == "video") {
            if (!mpvpaperAvailable()) {
                notify("mpvpaper not found: install mpvpaper for video wallpapers", true);
                // Still remember the choice so next/prev order stays predictable.
                try {
                    saveCurrent(path);
                } catch (...) {}
                return;
            }
            applyAnimated(path, "video");
            return;
        }

        if (kind == "gif") {
            if (mpvpaperAvailable()) {
                applyAnimated(path, "gif");
                return;
            }
            applyGifStatic(path, backend);
            return;
        }

        applyPhoto(path, backend);
    } catch (...) {
        try {
            saveCurrent(path);
        } catch (...) {}
    }
}
