// wallswitcher — thin plugin entry point.
// Logic lives in modules: util, config, wallpapers, state, exec,
// backend, dispatchers, lua_api. This file only registers them.
#include "dispatchers.hpp"
#include "globals.hpp"
#include "lua_api.hpp"
#include "version.hpp"

#include <hyprland/src/plugins/PluginAPI.hpp>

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
        C_MPV_OPTS = Hyprutils::Memory::makeShared<Config::Values::CStringValue>("plugin:wallswitcher:mpv_options",
                                                                                   "mpvpaper -o options for video/gif (dashless, e.g. no-audio loop)",
                                                                                   "no-audio loop");

        HyprlandAPI::addConfigValueV2(PHANDLE, C_FOLDER);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_BACKEND);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_FIT);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_TRANSITION);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_DURATION);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_FPS);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_RECURSIVE);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_NOTIFY);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_MENU_CMD);
        HyprlandAPI::addConfigValueV2(PHANDLE, C_MPV_OPTS);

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
        C_MPV_OPTS.reset();
    } catch (...) {}
    PHANDLE = nullptr;
}
