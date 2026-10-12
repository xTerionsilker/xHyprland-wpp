#include "wallpapers.hpp"
#include "config.hpp"
#include "globals.hpp"
#include "util.hpp"

#include <algorithm>

std::vector<std::string> listWallpapers() {
    std::vector<std::string> out;
    try {
        std::string folder = expandUser(cfgFolder());
        bool        rec    = false;
        try {
            rec = C_RECURSIVE ? C_RECURSIVE->value() : false;
        } catch (...) { rec = false; }

        std::error_code ec;
        if (!fs::exists(folder, ec) || !fs::is_directory(folder, ec))
            return out;

        auto pushIfPhoto = [&](const fs::directory_entry& e) {
            try {
                std::error_code ec2;
                if (!e.is_regular_file(ec2))
                    return;
                if (isPhoto(e.path()))
                    out.push_back(e.path().string());
            } catch (...) {}
        };

        if (rec) {
            for (auto it = fs::recursive_directory_iterator(folder, fs::directory_options::skip_permission_denied, ec);
                 it != fs::recursive_directory_iterator(); it.increment(ec)) {
                if (ec)
                    break;
                try {
                    pushIfPhoto(*it);
                } catch (...) { break; }
            }
        } else {
            for (auto it = fs::directory_iterator(folder, fs::directory_options::skip_permission_denied, ec);
                 it != fs::directory_iterator(); it.increment(ec)) {
                if (ec)
                    break;
                try {
                    pushIfPhoto(*it);
                } catch (...) { break; }
            }
        }

        std::sort(out.begin(), out.end());
    } catch (...) {
        // return whatever we collected so far (possibly empty) — never throw into the compositor
    }
    return out;
}

int indexOf(const std::vector<std::string>& v, const std::string& p) {
    try {
        if (p.empty() || v.empty())
            return -1;
        for (size_t i = 0; i < v.size(); i++) {
            if (v[i] == p)
                return (int)i;
        }
        // also try a basename match (state may hold a relative path)
        std::string base = baseName(p);
        if (base.empty())
            return -1;
        for (size_t i = 0; i < v.size(); i++) {
            try {
                if (baseName(v[i]) == base)
                    return (int)i;
            } catch (...) {}
        }
    } catch (...) {}
    return -1;
}
