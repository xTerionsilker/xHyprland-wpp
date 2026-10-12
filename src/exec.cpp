#include "exec.hpp"
#include "globals.hpp"

#include <hyprland/src/plugins/PluginAPI.hpp>

#include <cstdlib>
#include <thread>

void notify(const std::string& msg, bool err) {
    try {
        if (G_EXITING.load() || !PHANDLE)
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
