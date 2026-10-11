#include "wallpapers.hpp"
#include "config.hpp"
#include "globals.hpp"
#include "util.hpp"

#include <algorithm>

GroupedWallpapers listGrouped() {
    GroupedWallpapers out;
    try {
        std::string folder = expandUser(cfgFolder());
        bool        rec    = false;
        try {
            rec = C_RECURSIVE ? C_RECURSIVE->value() : false;
        } catch (...) { rec = false; }

        std::error_code ec;
        if (!fs::exists(folder, ec) || !fs::is_directory(folder, ec))
            return out;

        auto pushIfMedia = [&](const fs::directory_entry& e) {
            try {
                std::error_code ec2;
                if (!e.is_regular_file(ec2))
                    return;
                std::string kind = mediaKind(e.path());
                if (kind == "photo")
                    out.photos.push_back(e.path().string());
                else if (kind == "video")
                    out.videos.push_back(e.path().string());
                else if (kind == "gif")
                    out.gifs.push_back(e.path().string());
            } catch (...) {}
        };

        if (rec) {
            for (auto it = fs::recursive_directory_iterator(folder, fs::directory_options::skip_permission_denied, ec);
                 it != fs::recursive_directory_iterator(); it.increment(ec)) {
                if (ec)
                    break;
                try {
                    pushIfMedia(*it);
                } catch (...) { break; }
            }
        } else {
            for (auto it = fs::directory_iterator(folder, ec); it != fs::directory_iterator(); it.increment(ec)) {
                if (ec)
                    break;
                try {
                    pushIfMedia(*it);
                } catch (...) { break; }
            }
        }

        std::sort(out.photos.begin(), out.photos.end());
        std::sort(out.videos.begin(), out.videos.end());
        std::sort(out.gifs.begin(), out.gifs.end());
        out.all.reserve(out.photos.size() + out.videos.size() + out.gifs.size());
        out.all.insert(out.all.end(), out.photos.begin(), out.photos.end());
        out.all.insert(out.all.end(), out.videos.begin(), out.videos.end());
        out.all.insert(out.all.end(), out.gifs.begin(), out.gifs.end());
        std::sort(out.all.begin(), out.all.end());
    } catch (...) {
        // return whatever we collected so far (possibly empty) — never throw into the compositor
    }
    return out;
}

std::vector<std::string> listWallpapers() {
    try {
        return listGrouped().all;
    } catch (...) {
        return {};
    }
}

std::vector<std::string> listPhotos() {
    try {
        return listGrouped().photos;
    } catch (...) {
        return {};
    }
}

std::vector<std::string> listVideos() {
    try {
        return listGrouped().videos;
    } catch (...) {
        return {};
    }
}

std::vector<std::string> listGifs() {
    try {
        return listGrouped().gifs;
    } catch (...) {
        return {};
    }
}

int indexOf(const std::vector<std::string>& v, const std::string& p) {
    try {
        for (size_t i = 0; i < v.size(); i++) {
            if (v[i] == p)
                return (int)i;
        }
        // also try a basename match (state may hold a relative path)
        std::string base;
        try {
            base = fs::path(p).filename().string();
        } catch (...) { return -1; }
        for (size_t i = 0; i < v.size(); i++) {
            try {
                if (fs::path(v[i]).filename().string() == base)
                    return (int)i;
            } catch (...) {}
        }
    } catch (...) {}
    return -1;
}
