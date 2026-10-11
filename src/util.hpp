#pragma once

#include <filesystem>
#include <string>

namespace fs = std::filesystem;

std::string expandUser(const std::string& p);
std::string shellQuote(const std::string& s);
std::string trim(const std::string& s);
std::string toLower(std::string s);
// Strip a leading file:// prefix the pickers may hand back.
std::string stripFilePrefix(std::string s);
std::string baseName(const std::string& p);
bool        isImage(const fs::path& p);
