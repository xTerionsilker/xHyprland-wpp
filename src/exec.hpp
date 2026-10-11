#pragma once

#include <string>

// Hyprland notification (respects `notify`; errors always show).
// Detached `system()` runner — command is copied into the thread.
void notify(const std::string& msg, bool err = false);
void runDetached(const std::string& cmd);
