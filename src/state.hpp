#pragma once

#include <filesystem>
#include <string>

namespace fs = std::filesystem;

fs::path     stateFile();
std::string  loadCurrent();
void         saveCurrent(const std::string& p);
