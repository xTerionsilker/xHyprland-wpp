#include "wallpapers.hpp"
#include "config.hpp"
#include "globals.hpp"
#include "util.hpp"

#include <algorithm>
#include <utility>

// Group key of a wallpaper path: (subfolder, filename), both relative to
// the scanned folder. Root-level files get group "". The list stays flat
// (no separators) but is ordered by subfolder name, then filename.
// Never throws (used inside a sort comparator on the compositor thread).
namespace {
std::pair<std::string, std::string> groupKey(const std::string& folder, const std::string& p) {
    try {
        std::string prefix = folder;
        while (prefix.size() > 1 && prefix.back() == '/')
            prefix.pop_back();
        prefix += '/';
        std::string rel = p;
        if (rel.compare(0, prefix.size(), prefix) == 0)
            rel.erase(0, prefix.size());
        size_t slash = rel.rfind('/');
        if (slash == std::string::npos)
            return {"", rel};
        return {rel.substr(0, slash), rel.substr(slash + 1)};
    } catch (...) {
        return {"", p};
    }
}
} // namespace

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

        // Flat list, group-sorted: by subfolder name, then filename.
        // Root-level files (group "") come first. Comparator never throws.
        std::sort(out.begin(), out.end(), [&folder](const std::string& a, const std::string& b) {
            try {
                auto ka = groupKey(folder, a);
                auto kb = groupKey(folder, b);
                if (ka.first != kb.first)
                    return ka.first < kb.first;
                if (ka.second != kb.second)
                    return ka.second < kb.second;
                return a < b;
            } catch (...) {
                return a < b;
            }
        });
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
