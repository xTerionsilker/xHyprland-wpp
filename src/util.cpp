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
        while (a < b && std::isspace((unsigned char)s[a]))
            a++;
        while (b > a && std::isspace((unsigned char)s[b - 1]))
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
    if (s.rfind("file://", 0) == 0) {
        s = s.substr(7);
        // decode percent-encoding like %20 -> ' '
        std::string dec;
        dec.reserve(s.size());
        for (size_t i = 0; i < s.size(); ++i) {
            if (s[i] == '%' && i + 2 < s.size() && std::isxdigit((unsigned char)s[i + 1]) && std::isxdigit((unsigned char)s[i + 2])) {
                auto hexVal = [](char c) -> int {
                    if (c >= '0' && c <= '9') return c - '0';
                    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
                    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
                    return 0;
                };
                char ch = static_cast<char>((hexVal(s[i + 1]) << 4) | hexVal(s[i + 2]));
                dec += ch;
                i += 2;
            } else {
                dec += s[i];
            }
        }
        s = dec;
    }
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
