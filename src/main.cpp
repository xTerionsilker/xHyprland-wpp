#define WLR_USE_UNSTABLE

#include "globals.hpp"

#include <stdexcept>
#include <string>

// Mandatory: version check. Do NOT change this function.
APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    const std::string HASH        = __hyprland_api_get_hash();
    const std::string CLIENT_HASH = __hyprland_api_get_client_hash();

    if (HASH != CLIENT_HASH) {
        HyprlandAPI::addNotification(PHANDLE, "[xHyprland-wpp] Version mismatch: headers ver != running hyprland ver",
                                     CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
        throw std::runtime_error("[xHyprland-wpp] Version mismatch");
    }

    HyprlandAPI::addNotification(PHANDLE, "[xHyprland-wpp] Initialized successfully!", CHyprColor{0.2, 1.0, 0.2, 1.0}, 5000);

    // TODO: init hooks / dispatchers / config values here

    return {"xHyprland-wpp", "Wallpaper plugin for Hyprland", "xterion", "0.1"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    // TODO: cleanup hooks / unregister stuff here
}
