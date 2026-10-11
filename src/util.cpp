#include "util.hpp"

#include <cctype>
#include <cstdlib>
#include <unistd.h>
#include <vector>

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

std::string stripFilePrefix(std::string s) {
    if (s.rfind("file://", 0) == 0)
        s = s.substr(7);
    return s;
}

bool isPhoto(const fs::path& p) {
    try {
        static const std::vector<std::string> kExts = {"jpg", "jpeg", "png", "webp", "bmp", "tiff", "tif", "jxl", "avif"};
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

bool isGif(const fs::path& p) {
    try {
        std::string ext = toLower(p.extension().string());
        if (!ext.empty() && ext[0] == '.')
            ext = ext.substr(1);
        return ext == "gif";
    } catch (...) {
        return false;
    }
}

bool isVideo(const fs::path& p) {
    try {
        static const std::vector<std::string> kExts = {"mp4", "mkv", "webm", "mov", "avi", "m4v", "flv", "ogv"};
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

bool isImage(const fs::path& p) {
    // Kept for compatibility: stills + gifs (not video).
    try {
        return isPhoto(p) || isGif(p);
    } catch (...) {
        return false;
    }
}

std::string mediaKind(const std::string& p) {
    try {
        fs::path fp(p);
        if (isPhoto(fp))
            return "photo";
        if (isGif(fp))
            return "gif";
        if (isVideo(fp))
            return "video";
    } catch (...) {}
    return "";
}

std::string baseName(const std::string& p) {
    try {
        return fs::path(p).filename().string();
    } catch (...) {
        return p;
    }
}

bool commandExists(const std::string& name) {
    try {
        if (name.empty())
            return false;
        // Explicit path: check it directly.
        if (name.find('/') != std::string::npos) {
            std::error_code ec;
            return fs::is_regular_file(name, ec) && ::access(name.c_str(), X_OK) == 0;
        }
        const char* pathEnv = ::getenv("PATH");
        std::string paths   = (pathEnv && *pathEnv) ? pathEnv : "/usr/local/bin:/usr/bin:/bin";
        size_t      pos     = 0;
        while (pos <= paths.size()) {
            size_t end = paths.find(':', pos);
            if (end == std::string::npos)
                end = paths.size();
            std::string dir = paths.substr(pos, end - pos);
            if (dir.empty())
                dir = ".";
            std::string full = dir + "/" + name;
            std::error_code ec;
            if (fs::is_regular_file(full, ec) && ::access(full.c_str(), X_OK) == 0)
                return true;
            if (end == paths.size())
                break;
            pos = end + 1;
        }
        return false;
    } catch (...) {
        return false;
    }
}
