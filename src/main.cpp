#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/config/values/ConfigValues.hpp>
#include <hyprland/src/helpers/memory/Memory.hpp>

extern "C" {
#include <lua.h>
#include <lauxlib.h>
}

#include <algorithm>
#include <cctype>
#include <chrono>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <fstream>
#include <random>
#include <string>
#include <thread>
#include <vector>

#include "version.hpp"

namespace fs = std::filesystem;

inline HANDLE PHANDLE = nullptr;
static bool   G_EXITING = false;

// ── config handles ──────────────────────────────────────────────
static SP<Config::Values::CStringValue> C_FOLDER;
static SP<Config::Values::CStringValue> C_BACKEND; // auto | swww | hyprpaper
static SP<Config::Values::CStringValue> C_FIT;     // cover | contain | tile | fill
static SP<Config::Values::CStringValue> C_TRANSITION;
static SP<Config::Values::CFloatValue>  C_DURATION;
static SP<Config::Values::CIntValue>    C_FPS;
static SP<Config::Values::CBoolValue>   C_RECURSIVE;
static SP<Config::Values::CBoolValue>   C_NOTIFY;
static SP<Config::Values::CStringValue> C_MENU_CMD; // auto | custom shell command

namespace {

// ── helpers ─────────────────────────────────────────────────────

std::string expandUser(const std::string& p) {
    try {
        if (p.empty() || p[0] != '~')
            return p;
        const char* h = std::getenv("HOME");
        if (!h)
            return p;
        if (p.size() == 1 || p[1] == '/')
            return std::string(h) + p.substr(1);
        return p;
    } catch (...) {
        return p;
    }
}

std::string shellQuote(const std::string& s) {
    std::string o = "'";
    for (char c : s) {
        if (c == '\'')
            o += "'\\''";
        else
            o += c;
    }
    o += "'";
    return o;
}

std::string trim(const std::string& s) {
    size_t a = 0, b = s.size();
    while (a < b && std::isspace((unsigned char)s[a]))
        a++;
    while (b > a && std::isspace((unsigned char)s[b - 1]))
        b--;
    // strip surrounding quotes: "..." or '...'
    if (b - a >= 2 && ((s[a] == '"' && s[b - 1] == '"') || (s[a] == '\'' && s[b - 1] == '\''))) {
        a++;
        b--;
    }
    return s.substr(a, b - a);
}

std::string toLower(std::string s) {
    for (auto& c : s)
        c = (char)std::tolower((unsigned char)c);
    return s;
}

// Strip a leading file:// prefix the pickers may hand back.
std::string stripFilePrefix(std::string s) {
    if (s.rfind("file://", 0) == 0)
        s = s.substr(7);
    return s;
}

bool isImage(const fs::path& p) {
    try {
        static const std::vector<std::string> kExts = {"jpg", "jpeg", "png", "webp", "bmp", "gif", "tiff", "tif", "jxl", "avif"};
        std::string ext = toLower(p.extension().string());
        if (!ext.empty() && ext[0] == '.')
            ext = ext.substr(1);
        for (auto& e : kExts) {
            if (ext == e)
                return true;
        }
        return false;
    } catch (...) {
        return false;
    }
}

std::string cfgFolder() {
    try {
        if (C_FOLDER)
            return C_FOLDER->value();
    } catch (...) {}
    return "~/Pictures/Wallpapers";
}

std::vector<std::string> listWallpapers() {
    std::vector<std::string> out;
    try {
        std::string folder = expandUser(cfgFolder());
        bool        rec    = false;
        try {
            rec = C_RECURSIVE ? C_RECURSIVE->value() : false;
        } catch (...) { rec = false; }

        std::error_code ec;
        if (!fs::exists(folder, ec) || !fs::is_directory(folder, ec))
            return out;

        auto pushIfImg = [&](const fs::directory_entry& e) {
            try {
                std::error_code ec2;
                if (!e.is_regular_file(ec2))
                    return;
                if (isImage(e.path()))
                    out.push_back(e.path().string());
            } catch (...) {}
        };

        if (rec) {
            for (auto it = fs::recursive_directory_iterator(folder, fs::directory_options::skip_permission_denied, ec);
                 it != fs::recursive_directory_iterator(); it.increment(ec)) {
                if (ec)
                    break;
                try {
                    pushIfImg(*it);
                } catch (...) { break; }
            }
        } else {
            for (auto it = fs::directory_iterator(folder, ec); it != fs::directory_iterator(); it.increment(ec)) {
                if (ec)
                    break;
                try {
                    pushIfImg(*it);
                } catch (...) { break; }
            }
        }

        std::sort(out.begin(), out.end());
    } catch (...) {
        // return whatever we collected so far (possibly empty) — never throw into the compositor
    }
    return out;
}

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

void notify(const std::string& msg, bool err = false) {
    try {
        if (G_EXITING || !PHANDLE)
            return;
        bool want = true;
        try {
            want = C_NOTIFY ? C_NOTIFY->value() : true;
        } catch (...) { want = true; }
        if (!want && !err)
            return;
        CHyprColor col = err ? CHyprColor{1.0, 0.25, 0.25, 1.0} : CHyprColor{0.25, 0.8, 0.5, 1.0};
        HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] " + msg, col, 3500);
    } catch (...) {}
}

void runDetached(const std::string& cmd) {
    try {
        // cmd is copied into the thread: safe if the plugin unloads while it runs.
        // Exceptions inside a detached thread would terminate the compositor, so swallow everything.
        std::thread([cmd] {
            try {
                ::system(cmd.c_str());
            } catch (...) {}
        }).detach();
    } catch (...) {}
}

bool swwwAlive() {
    try {
        // timeout(1) keeps a wedged daemon from freezing the compositor thread.
        int rc = ::system("command -v timeout >/dev/null 2>&1 && timeout 2 swww query >/dev/null 2>&1 || swww query >/dev/null 2>&1");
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
        static std::string                                  cached;
        static std::chrono::steady_clock::time_point        when{};
        static bool                                         have = false;
        auto                                                now  = std::chrono::steady_clock::now();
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

std::string validatedFit() {
    try {
        std::string fit = toLower(trim(C_FIT ? C_FIT->value() : "cover"));
        if (fit == "cover" || fit == "contain" || fit == "tile" || fit == "fill")
            return fit;
    } catch (...) {}
    return "cover";
}

void applyWallpaper(const std::string& path) {
    try {
        std::string backend = effectiveBackend();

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
    } catch (...) {
        try {
            saveCurrent(path);
        } catch (...) {}
    }
}

int indexOf(const std::vector<std::string>& v, const std::string& p) {
    try {
        for (size_t i = 0; i < v.size(); i++) {
            if (v[i] == p)
                return (int)i;
        }
        // also try a basename match (state may hold a relative path)
        std::string base;
        try {
            base = fs::path(p).filename().string();
        } catch (...) { return -1; }
        for (size_t i = 0; i < v.size(); i++) {
            try {
                if (fs::path(v[i]).filename().string() == base)
                    return (int)i;
            } catch (...) {}
        }
    } catch (...) {}
    return -1;
}

std::string baseName(const std::string& p) {
    try {
        return fs::path(p).filename().string();
    } catch (...) {
        return p;
    }
}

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
                    if (fs::exists(c, ec))
                        return shellQuote(c);
                } else {
                    // check presence in PATH
                    int rc = ::system(("command -v " + c + " >/dev/null 2>&1").c_str());
                    if (rc == 0)
                        return c;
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
    // Pass the folder via env so the menu does not depend on config
    std::string full = "WALL_DIR=" + shellQuote(folder) + " nohup " + cmd + " >/dev/null 2>&1 &";
    runDetached(full);
    return {};
}

// ── crash-proof wrappers: no exception may ever escape into the compositor ──

template <typename F> SDispatchResult guardDispatch(F&& f, std::string arg) {
    try {
        if (G_EXITING || !PHANDLE)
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

} // namespace

// ── Lua API (for lua config: hl.plugin.wallswitcher.*) ──────────
// V2 dispatchers are invisible to hl.dispatch, so duplicate everything as Lua functions.
// Each one is noexcept-guarded: a Lua callback must never throw into Hyprland.
static int luaNext(lua_State* L) {
    (void)L;
    try {
        ::onNext("");
    } catch (...) {}
    return 0;
}
static int luaPrev(lua_State* L) {
    (void)L;
    try {
        ::onPrev("");
    } catch (...) {}
    return 0;
}
static int luaRandom(lua_State* L) {
    (void)L;
    try {
        ::onRandom("");
    } catch (...) {}
    return 0;
}
static int luaMenu(lua_State* L) {
    (void)L;
    try {
        ::onMenu("");
    } catch (...) {}
    return 0;
}
static int luaCurrent(lua_State* L) {
    (void)L;
    try {
        ::onCurrent("");
    } catch (...) {}
    return 0;
}
static int luaInfo(lua_State* L) {
    (void)L;
    try {
        ::onInfo("");
    } catch (...) {}
    return 0;
}
static int luaSet(lua_State* L) {
    try {
        const char* a = nullptr;
        try {
            a = lua_tostring(L, 1);
        } catch (...) { a = nullptr; }
        ::onSet(a ? a : "");
    } catch (...) {}
    return 0;
}

// ── entry points ────────────────────────────────────────────────

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE   = handle;
    G_EXITING = false;

    try {
        const std::string HASH        = __hyprland_api_get_hash();
        const std::string CLIENT_HASH = __hyprland_api_get_client_hash();
        if (HASH != CLIENT_HASH) {
            // NOTE: never throw across the plugin boundary — an uncaught
            // exception here terminates the whole compositor. Notify and
            // return; Hyprland ejects the .so on its own hash check anyway.
            try {
                HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] Version mismatch (headers != running hyprland). Rebuild the plugin.",
                                             CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
            } catch (...) {}
            return {"wallswitcher", "Version mismatch — rebuild against running Hyprland", "xHyprland-wpp", WALLSWITCHER_VERSION};
        }

        C_FOLDER     = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:folder", "Wallpaper folder", "~/Pictures/Wallpapers");
        C_BACKEND    = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:backend", "auto | swww | hyprpaper", "auto");
        C_FIT        = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:fit_mode", "fit for hyprpaper: cover|contain|tile|fill", "cover");
        C_TRANSITION = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:transition_type", "swww transition type", "grow");
        C_DURATION   = Hyprutils::Memory::makeShared<Config::Values::CFloatValue>("plugin:wallswitcher:transition_duration", "swww transition duration (sec)", 2.0f);
        C_FPS        = Hyprutils::Memory::makeShared<Config::Values::CIntValue>("plugin:wallswitcher:transition_fps", "swww transition FPS", 60);
        C_RECURSIVE  = Hyprutils::Memory::makeShared<Config::Values::CBoolValue>("plugin:wallswitcher:recursive", "Scan subfolders", false);
        C_NOTIFY     = Hyprutils::Memory::makeShared<Config::Values::CBoolValue>("plugin:wallswitcher:notify", "Show notifications", true);
        C_MENU_CMD   = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:menu_command",
                                                                                   "Menu command (auto = find wallmenu.sh)", "auto");

        HyprlandAPI::addConfigValueV2(PHANDLE, C_FOLDER);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_BACKEND);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_FIT);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_TRANSITION);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_DURATION);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_FPS);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_RECURSIVE);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_NOTIFY);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_MENU_CMD);

        bool ok = true;
        try {
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:next", ::onNext);
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:prev", ::onPrev);
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:random", ::onRandom);
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:set", ::onSet);
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:menu", ::onMenu);
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:current", ::onCurrent);
            ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:info", ::onInfo);
        } catch (...) { ok = false; }
        if (!ok) {
            try {
                HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] Failed to register dispatchers", CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
            } catch (...) {}
        }

        try {
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "next", ::luaNext);
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "prev", ::luaPrev);
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "random", ::luaRandom);
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "set", ::luaSet);
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "menu", ::luaMenu);
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "current", ::luaCurrent);
            HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "info", ::luaInfo);
        } catch (...) {}

        // NOTE: no HyprlandAPI::reloadConfig() here. Queuing a config reload
        // from inside pluginInit re-enters config parsing while the plugin is
        // still loading and can hang or crash the compositor. Values are
        // picked up without it.

        try {
            HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] loaded v" WALLSWITCHER_VERSION, CHyprColor{0.25, 0.8, 0.5, 1.0}, 2500);
        } catch (...) {}
    } catch (...) {
        // last-resort guard: init must never throw into Hyprland
        try {
            if (PHANDLE)
                HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] init failed (caught exception)", CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
        } catch (...) {}
    }

    return {"wallswitcher", "Easy wallpaper switching from a folder (next/prev/random + rofi/wofi menu with previews)", "xHyprland-wpp", WALLSWITCHER_VERSION};
}

APICALL EXPORT void PLUGIN_EXIT() {
    // Mark exiting first so in-flight dispatchers bail out instead of
    // touching freed state. Detached worker threads only own a std::string
    // copy of their shell command, so they stay safe after unload.
    // Hyprland cleans up dispatchers and config values itself.
    G_EXITING = true;
    try {
        C_FOLDER.reset();
        C_BACKEND.reset();
        C_FIT.reset();
        C_TRANSITION.reset();
        C_DURATION.reset();
        C_FPS.reset();
        C_RECURSIVE.reset();
        C_NOTIFY.reset();
        C_MENU_CMD.reset();
    } catch (...) {}
    PHANDLE = nullptr;
}
