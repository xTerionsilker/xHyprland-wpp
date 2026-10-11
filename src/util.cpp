#include "util.hpp"

#include <cctype>
#include <cstdlib>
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

std::string baseName(const std::string& p) {
    try {
        return fs::path(p).filename().string();
    } catch (...) {
        return p;
    }
}
