#include "dispatchers.hpp"
#include "backend.hpp"
#include "config.hpp"
#include "exec.hpp"
#include "globals.hpp"
#include "state.hpp"
#include "util.hpp"
#include "wallpapers.hpp"

#include <algorithm>
#include <cstdlib>
#include <random>

namespace {

// ── dispatcher implementations (never called directly; wrappers add try/catch) ──

SDispatchResult onNextImpl(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("folder empty or not found: " + cfgFolder(), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    int cur  = indexOf(walls, loadCurrent());
    int next = (cur + 1) % (int)walls.size();
    applyWallpaper(walls[(size_t)next]);
    notify(baseName(walls[(size_t)next]));
    return {};
}

SDispatchResult onPrevImpl(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("folder empty or not found: " + cfgFolder(), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    int cur  = indexOf(walls, loadCurrent());
    int prev = cur <= 0 ? (int)walls.size() - 1 : cur - 1;
    applyWallpaper(walls[(size_t)prev]);
    notify(baseName(walls[(size_t)prev]));
    return {};
}

SDispatchResult onRandomImpl(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("folder empty or not found: " + cfgFolder(), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    if (walls.size() == 1) {
        applyWallpaper(walls[0]);
        notify(baseName(walls[0]));
        return {};
    }
    int cur = indexOf(walls, loadCurrent());
    // thread_local: no shared state across threads, uniform distribution (no modulo bias)
    thread_local std::mt19937 rng{std::random_device{}()};
    std::uniform_int_distribution<int> dist(0, (int)walls.size() - 1);
    int next = cur;
    for (int tries = 0; tries < 8 && next == cur; tries++)
        next = dist(rng);
    if (next == cur)
        next = (cur + 1) % (int)walls.size();
    applyWallpaper(walls[(size_t)next]);
    notify(baseName(walls[(size_t)next]));
    return {};
}

SDispatchResult onSetImpl(std::string arg) {
    std::string a = trim(stripFilePrefix(trim(arg)));
    if (a.empty()) {
        notify("usage: wallswitcher:set <path|filename|index>", true);
        return {.passEvent = false, .success = false, .error = "empty arg"};
    }
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("folder empty or not found", true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }

    // index?
    bool allDigits = !a.empty() && std::all_of(a.begin(), a.end(), ::isdigit);
    if (allDigits) {
        long idx = -1;
        try {
            idx = std::stol(a);
        } catch (...) {
            notify("bad index: " + a, true);
            return {.passEvent = false, .success = false, .error = "bad index"};
        }
        if (idx < 0 || idx >= (long)walls.size()) {
            notify("index out of range (0.." + std::to_string(walls.size() - 1) + ")", true);
            return {.passEvent = false, .success = false, .error = "index out of range"};
        }
        applyWallpaper(walls[(size_t)idx]);
        notify(baseName(walls[(size_t)idx]));
        return {};
    }

    std::string expanded = expandUser(a);
    // absolute path
    try {
        if (fs::path(expanded).is_absolute()) {
            std::error_code ec;
            if (!fs::exists(expanded, ec)) {
                notify("file not found: " + expanded, true);
                return {.passEvent = false, .success = false, .error = "file not found"};
            }
            applyWallpaper(expanded);
            notify(baseName(expanded));
            return {};
        }
    } catch (...) {
        notify("bad path: " + a, true);
        return {.passEvent = false, .success = false, .error = "bad path"};
    }
    // filename from the folder
    for (auto& w : walls) {
        if (baseName(w) == a) {
            applyWallpaper(w);
            notify(a);
            return {};
        }
    }
    // path relative to the folder (C_FOLDER is checked — it used to be dereferenced blindly)
    try {
        fs::path cand = fs::path(expandUser(cfgFolder())) / a;
        std::error_code ec;
        if (fs::exists(cand, ec)) {
            applyWallpaper(cand.string());
            notify(cand.filename().string());
            return {};
        }
    } catch (...) {}

    notify("wallpaper not found: " + a, true);
    return {.passEvent = false, .success = false, .error = "not found"};
}

SDispatchResult onCurrentImpl(std::string) {
    std::string cur = loadCurrent();
    if (cur.empty())
        cur = "(nothing selected yet)";
    else {
        auto  walls = listWallpapers();
        int   i     = indexOf(walls, cur);
        if (i >= 0)
            cur = std::to_string(i + 1) + "/" + std::to_string(walls.size()) + ": " + cur;
    }
    notify("current: " + cur);
    return {};
}

SDispatchResult onInfoImpl(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("folder empty or not found: " + cfgFolder(), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    int cur = indexOf(walls, loadCurrent());
    std::string msg = std::to_string(walls.size()) + " wallpapers, backend=" + effectiveBackend();
    if (cur >= 0)
        msg += ", current " + std::to_string(cur + 1) + "/" + std::to_string(walls.size()) + ": " + baseName(walls[(size_t)cur]);
    else
        msg += " (nothing selected yet)";
    notify(msg);
    return {};
}

std::string resolveMenuCmd() {
    try {
        std::string cfg;
        try {
            cfg = C_MENU_CMD ? trim(C_MENU_CMD->value()) : "auto";
        } catch (...) { cfg = "auto"; }
        if (!cfg.empty() && cfg != "auto")
            return cfg;

        const char* h = std::getenv("HOME");
        std::string home = h ? h : "";
        std::vector<std::string> cands;
        if (!home.empty())
            cands.push_back(home + "/.config/hypr/scripts/wallmenu.sh");
        cands.push_back("xhyprland-wpp-menu");
        cands.push_back("wallmenu.sh");

        for (auto& c : cands) {
            try {
                if (c.find('/') != std::string::npos) {
                    std::error_code ec;
                    if (fs::exists(c, ec)) {
                        // If executable bit is missing on the script, invoke via bash
                        if (::access(c.c_str(), X_OK) != 0)
                            return "bash " + shellQuote(c);
                        return shellQuote(c);
                    }
                } else {
                    // check presence in PATH (fork-free: see commandExists)
                    try {
                        if (commandExists(c))
                            return c;
                    } catch (...) {}
                }
            } catch (...) {}
        }
    } catch (...) {}
    return "";
}

SDispatchResult onMenuImpl(std::string) {
    std::string cmd = resolveMenuCmd();
    if (cmd.empty()) {
        notify("menu script not found. Copy scripts/wallmenu.sh to ~/.config/hypr/scripts/ (see README)", true);
        return {.passEvent = false, .success = false, .error = "menu script not found"};
    }
    std::string folder = expandUser(cfgFolder());
    std::string cur;
    try {
        cur = loadCurrent();
    } catch (...) { cur = ""; }
    bool rec = false;
    try {
        rec = C_RECURSIVE ? C_RECURSIVE->value() : false;
    } catch (...) { rec = false; }
    std::string recStr = rec ? "1" : "0";
    // Pass folder, current wallpaper, and recursive setting via env so the menu
    // opens centered on it even when the state file is unreadable from the script side.
    std::string full = "WALL_DIR=" + shellQuote(folder) + " WALL_CURRENT=" + shellQuote(cur) +
                       " WALL_RECURSIVE=" + recStr + " nohup " + cmd + " >/dev/null 2>&1 &";
    runDetached(full);
    return {};
}

// ── crash-proof wrappers: no exception may ever escape into the compositor ──

template <typename F> SDispatchResult guardDispatch(F&& f, std::string arg) {
    try {
        if (G_EXITING.load() || !PHANDLE)
            return {.passEvent = false, .success = false, .error = "unloading"};
        return f(arg);
    } catch (const std::exception& e) {
        try {
            notify(std::string("internal error: ") + e.what(), true);
        } catch (...) {}
        return {.passEvent = false, .success = false, .error = "internal error"};
    } catch (...) {
        try {
            notify("internal error", true);
        } catch (...) {}
        return {.passEvent = false, .success = false, .error = "internal error"};
    }
}

} // namespace

SDispatchResult onNext(std::string a) {
    return guardDispatch(onNextImpl, a);
}
SDispatchResult onPrev(std::string a) {
    return guardDispatch(onPrevImpl, a);
}
SDispatchResult onRandom(std::string a) {
    return guardDispatch(onRandomImpl, a);
}
SDispatchResult onSet(std::string a) {
    return guardDispatch(onSetImpl, a);
}
SDispatchResult onCurrent(std::string a) {
    return guardDispatch(onCurrentImpl, a);
}
SDispatchResult onInfo(std::string a) {
    return guardDispatch(onInfoImpl, a);
}
SDispatchResult onMenu(std::string a) {
    return guardDispatch(onMenuImpl, a);
}
