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
bool        isPhoto(const fs::path& p);
bool        isGif(const fs::path& p);
bool        isVideo(const fs::path& p);
bool        isImage(const fs::path& p);
// "photo" | "gif" | "video" | "" — never throws.
std::string mediaKind(const std::string& p);
// PATH lookup without fork: system()/popen() exit codes are unreliable here
// (the compositor reaps spawned children, so waitpid fails). Never throws.
bool commandExists(const std::string& name);
