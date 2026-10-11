#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/config/values/ConfigValues.hpp>
#include <hyprland/src/helpers/memory/Memory.hpp>

extern "C" {
#include <lua.h>
#include <lauxlib.h>
}

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <random>
#include <string>
#include <thread>
#include <vector>

#include "version.hpp"

namespace fs = std::filesystem;

inline HANDLE PHANDLE = nullptr;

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
    if (p.empty() || p[0] != '~')
        return p;
    const char* h = std::getenv("HOME");
    if (!h)
        return p;
    if (p.size() == 1 || p[1] == '/')
        return std::string(h) + p.substr(1);
    return p;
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

bool isImage(const fs::path& p) {
    static const std::vector<std::string> kExts = {"jpg", "jpeg", "png", "webp", "bmp", "gif", "tiff", "tif", "jxl", "avif"};
    std::string ext = toLower(p.extension().string());
    if (!ext.empty() && ext[0] == '.')
        ext = ext.substr(1);
    for (auto& e : kExts) {
        if (ext == e)
            return true;
    }
    return false;
}

std::vector<std::string> listWallpapers() {
    std::vector<std::string> out;
    std::string folder = expandUser(C_FOLDER ? C_FOLDER->value() : "~/Pictures/Wallpapers");
    bool        rec    = C_RECURSIVE ? C_RECURSIVE->value() : false;

    std::error_code ec;
    if (!fs::exists(folder, ec) || !fs::is_directory(folder, ec))
        return out;

    auto pushIfImg = [&](const fs::directory_entry& e) {
        std::error_code ec2;
        if (!e.is_regular_file(ec2))
            return;
        if (isImage(e.path()))
            out.push_back(e.path().string());
    };

    if (rec) {
        for (auto it = fs::recursive_directory_iterator(folder, fs::directory_options::skip_permission_denied, ec); it != fs::recursive_directory_iterator();
             it.increment(ec)) {
            if (ec)
                break;
            pushIfImg(*it);
        }
    } else {
        for (auto it = fs::directory_iterator(folder, ec); it != fs::directory_iterator(); it.increment(ec)) {
            if (ec)
                break;
            pushIfImg(*it);
        }
    }

    std::sort(out.begin(), out.end());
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
    std::ifstream f(stateFile());
    if (!f)
        return "";
    std::string line;
    std::getline(f, line);
    return trim(line);
}

void saveCurrent(const std::string& p) {
    std::ofstream f(stateFile(), std::ios::trunc);
    if (f)
        f << p << "\n";
}

void notify(const std::string& msg, bool err = false) {
    if (C_NOTIFY && !C_NOTIFY->value() && !err)
        return;
    CHyprColor col = err ? CHyprColor{1.0, 0.25, 0.25, 1.0} : CHyprColor{0.25, 0.8, 0.5, 1.0};
    HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] " + msg, col, 3500);
}

void runDetached(const std::string& cmd) {
    std::thread([cmd] { ::system(cmd.c_str()); }).detach();
}

bool swwwAlive() {
    // swww query возвращает 0 только если демон запущен
    int rc = ::system("swww query >/dev/null 2>&1");
    return rc == 0;
}

std::string effectiveBackend() {
    std::string b = toLower(trim(C_BACKEND ? C_BACKEND->value() : "auto"));
    if (b == "swww" || b == "hyprpaper")
        return b;
    // auto
    if (swwwAlive())
        return "swww";
    return "hyprpaper";
}

void applyWallpaper(const std::string& path) {
    std::string backend = effectiveBackend();

    if (backend == "swww") {
        std::string t   = C_TRANSITION ? trim(C_TRANSITION->value()) : "grow";
        float       dur = C_DURATION ? C_DURATION->value() : 2.0f;
        int         fps = C_FPS ? C_FPS->value() : 60;
        if (t.empty())
            t = "grow";
        std::string cmd = "swww img " + shellQuote(path) + " --transition-type " + shellQuote(t) + " --transition-duration " +
            std::to_string(dur) + " --transition-fps " + std::to_string(fps) + " >/dev/null 2>&1";
        runDetached(cmd);
    } else {
        std::string fit = C_FIT ? trim(C_FIT->value()) : "cover";
        if (fit.empty())
            fit = "cover";
        // Новый синтаксис hyprpaper (0.8+): wallpaper "mon,path,fit".
        // Пустой mon = fallback на все мониторы. Для старых версий fallback на reload.
        std::string arg     = "," + path + "," + fit;
        std::string argOld  = "," + path;
        std::string cmd     = "hyprctl hyprpaper wallpaper " + shellQuote(arg) + " >/dev/null 2>&1 || hyprctl hyprpaper reload " +
            shellQuote(argOld) + " >/dev/null 2>&1 || hyprctl hyprpaper wallpaper " + shellQuote(argOld) + " >/dev/null 2>&1";
        runDetached(cmd);
    }

    saveCurrent(path);
}

int indexOf(const std::vector<std::string>& v, const std::string& p) {
    for (size_t i = 0; i < v.size(); i++) {
        if (v[i] == p)
            return (int)i;
    }
    // попробуем сравнить по basename (состояние могло сохранить относительный путь)
    std::string base = fs::path(p).filename().string();
    for (size_t i = 0; i < v.size(); i++) {
        if (fs::path(v[i]).filename().string() == base)
            return (int)i;
    }
    return -1;
}

// ── dispatchers ─────────────────────────────────────────────────

SDispatchResult onNext(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("папка пуста или не найдена: " + (C_FOLDER ? C_FOLDER->value() : "?"), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    int cur  = indexOf(walls, loadCurrent());
    int next = (cur + 1) % (int)walls.size();
    applyWallpaper(walls[(size_t)next]);
    notify(fs::path(walls[(size_t)next]).filename().string());
    return {};
}

SDispatchResult onPrev(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("папка пуста или не найдена: " + (C_FOLDER ? C_FOLDER->value() : "?"), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    int cur  = indexOf(walls, loadCurrent());
    int prev = cur <= 0 ? (int)walls.size() - 1 : cur - 1;
    applyWallpaper(walls[(size_t)prev]);
    notify(fs::path(walls[(size_t)prev]).filename().string());
    return {};
}

SDispatchResult onRandom(std::string) {
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("папка пуста или не найдена: " + (C_FOLDER ? C_FOLDER->value() : "?"), true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }
    if (walls.size() == 1) {
        applyWallpaper(walls[0]);
        notify(fs::path(walls[0]).filename().string());
        return {};
    }
    int              cur = indexOf(walls, loadCurrent());
    static std::mt19937 rng{std::random_device{}()};
    int              next = cur;
    while (next == cur)
        next = (int)(rng() % walls.size());
    applyWallpaper(walls[(size_t)next]);
    notify(fs::path(walls[(size_t)next]).filename().string());
    return {};
}

SDispatchResult onSet(std::string arg) {
    std::string a = trim(arg);
    if (a.empty()) {
        notify("использование: wallswitcher:set <путь|имя файла|индекс>", true);
        return {.passEvent = false, .success = false, .error = "empty arg"};
    }
    auto walls = listWallpapers();
    if (walls.empty()) {
        notify("папка пуста или не найдена", true);
        return {.passEvent = false, .success = false, .error = "wallpaper folder empty"};
    }

    // индекс?
    bool allDigits = !a.empty() && std::all_of(a.begin(), a.end(), ::isdigit);
    if (allDigits) {
        int idx = std::stoi(a);
        if (idx < 0 || idx >= (int)walls.size()) {
            notify("индекс вне диапазона (0.." + std::to_string(walls.size() - 1) + ")", true);
            return {.passEvent = false, .success = false, .error = "index out of range"};
        }
        applyWallpaper(walls[(size_t)idx]);
        notify(fs::path(walls[(size_t)idx]).filename().string());
        return {};
    }

    std::string expanded = expandUser(a);
    // абсолютный путь
    if (fs::path(expanded).is_absolute()) {
        if (!fs::exists(expanded)) {
            notify("файл не найден: " + expanded, true);
            return {.passEvent = false, .success = false, .error = "file not found"};
        }
        applyWallpaper(expanded);
        notify(fs::path(expanded).filename().string());
        return {};
    }
    // имя файла из папки
    for (auto& w : walls) {
        if (fs::path(w).filename().string() == a) {
            applyWallpaper(w);
            notify(a);
            return {};
        }
    }
    // относительный путь от папки
    std::string folder = expandUser(C_FOLDER->value());
    fs::path    cand   = fs::path(folder) / a;
    if (fs::exists(cand)) {
        applyWallpaper(cand.string());
        notify(cand.filename().string());
        return {};
    }

    notify("не нашёл обоину: " + a, true);
    return {.passEvent = false, .success = false, .error = "not found"};
}

SDispatchResult onCurrent(std::string) {
    std::string cur = loadCurrent();
    if (cur.empty())
        cur = "(ещё не выбирали)";
    notify("текущие: " + cur);
    return {};
}

std::string resolveMenuCmd() {
    std::string cfg = C_MENU_CMD ? trim(C_MENU_CMD->value()) : "auto";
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
        if (c.find('/') != std::string::npos) {
            if (fs::exists(c))
                return shellQuote(c);
        } else {
            // проверка наличия в PATH
            int rc = ::system(("command -v " + c + " >/dev/null 2>&1").c_str());
            if (rc == 0)
                return c;
        }
    }
    return "";
}

SDispatchResult onMenu(std::string) {
    std::string cmd = resolveMenuCmd();
    if (cmd.empty()) {
        notify("меню-скрипт не найден. Скопируй scripts/wallmenu.sh в ~/.config/hypr/scripts/ (см. README)", true);
        return {.passEvent = false, .success = false, .error = "menu script not found"};
    }
    std::string folder = expandUser(C_FOLDER ? C_FOLDER->value() : "~/Pictures/Wallpapers");
    // Передаём папку через env, чтобы меню не зависело от конфига
    std::string full = "WALL_DIR=" + shellQuote(folder) + " nohup " + cmd + " >/dev/null 2>&1 &";
    runDetached(full);
    return {};
}

} // namespace

// ── Lua API (для lua-конфига: hl.plugin.wallswitcher.*) ──────────
// V2-диспетчеры не видны из hl.dispatch, поэтому дублируем всё Lua-функциями.
static int luaNext(lua_State* L) {
    (void)L;
    ::onNext("");
    return 0;
}
static int luaPrev(lua_State* L) {
    (void)L;
    ::onPrev("");
    return 0;
}
static int luaRandom(lua_State* L) {
    (void)L;
    ::onRandom("");
    return 0;
}
static int luaMenu(lua_State* L) {
    (void)L;
    ::onMenu("");
    return 0;
}
static int luaCurrent(lua_State* L) {
    (void)L;
    ::onCurrent("");
    return 0;
}
static int luaSet(lua_State* L) {
    const char* a = lua_tostring(L, 1);
    ::onSet(a ? a : "");
    return 0;
}

// ── entry points ────────────────────────────────────────────────

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    const std::string HASH        = __hyprland_api_get_hash();
    const std::string CLIENT_HASH = __hyprland_api_get_client_hash();
    if (HASH != CLIENT_HASH) {
        HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] Version mismatch (headers != running hyprland). Пересобери плагин.",
                                     CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
        throw std::runtime_error("[wallswitcher] Version mismatch");
    }

    C_FOLDER     = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:folder", "Папка с обоями", "~/Pictures/Wallpapers");
    C_BACKEND    = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:backend", "auto | swww | hyprpaper", "auto");
    C_FIT        = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:fit_mode", "fit для hyprpaper: cover|contain|tile|fill", "cover");
    C_TRANSITION = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:transition_type", "Тип перехода swww", "grow");
    C_DURATION   = Hyprutils::Memory::makeShared<Config::Values::CFloatValue>("plugin:wallswitcher:transition_duration", "Длительность перехода swww (сек)", 2.0f);
    C_FPS        = Hyprutils::Memory::makeShared<Config::Values::CIntValue>("plugin:wallswitcher:transition_fps", "FPS перехода swww", 60);
    C_RECURSIVE  = Hyprutils::Memory::makeShared<Config::Values::CBoolValue>("plugin:wallswitcher:recursive", "Сканировать подпапки", false);
    C_NOTIFY     = Hyprutils::Memory::makeShared<Config::Values::CBoolValue>("plugin:wallswitcher:notify", "Показывать нотификации", true);
    C_MENU_CMD   = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:menu_command",
                                                                               "Команда меню (auto = искать wallmenu.sh)", "auto");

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
    ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:next", ::onNext);
    ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:prev", ::onPrev);
    ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:random", ::onRandom);
    ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:set", ::onSet);
    ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:menu", ::onMenu);
    ok &= HyprlandAPI::addDispatcherV2(PHANDLE, "wallswitcher:current", ::onCurrent);
    if (!ok)
        HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] Не смог зарегистрировать dispatchers", CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);

    HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "next", ::luaNext);
    HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "prev", ::luaPrev);
    HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "random", ::luaRandom);
    HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "set", ::luaSet);
    HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "menu", ::luaMenu);
    HyprlandAPI::addLuaFunction(PHANDLE, "wallswitcher", "current", ::luaCurrent);

    HyprlandAPI::reloadConfig();

    HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] загружен v" WALLSWITCHER_VERSION, CHyprColor{0.25, 0.8, 0.5, 1.0}, 2500);

    return {"wallswitcher", "Удобная смена обоев из папки (next/prev/random + rofi/wofi меню с превью)", "xHyprland-wpp", WALLSWITCHER_VERSION};
}

APICALL EXPORT void PLUGIN_EXIT() {
    // Hyprland сам чистит dispatchers и config values
}
