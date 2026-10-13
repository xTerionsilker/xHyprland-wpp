#include "lua_api.hpp"
#include "backend.hpp"
#include "dispatchers.hpp"
#include "state.hpp"
#include "wallpapers.hpp"

extern "C" {
#include <lauxlib.h>
}

int luaNext(lua_State* L) {
    (void)L;
    try {
        ::onNext("");
    } catch (...) {}
    return 0;
}

int luaPrev(lua_State* L) {
    (void)L;
    try {
        ::onPrev("");
    } catch (...) {}
    return 0;
}

int luaRandom(lua_State* L) {
    (void)L;
    try {
        ::onRandom("");
    } catch (...) {}
    return 0;
}

int luaMenu(lua_State* L) {
    (void)L;
    try {
        ::onMenu("");
    } catch (...) {}
    return 0;
}

int luaCurrent(lua_State* L) {
    try {
        ::onCurrent("");
        std::string cur = loadCurrent();
        lua_pushstring(L, cur.c_str());
        return 1;
    } catch (...) {}
    return 0;
}

int luaInfo(lua_State* L) {
    try {
        ::onInfo("");
        auto        walls = listWallpapers();
        std::string cur   = loadCurrent();
        std::string b     = effectiveBackend();
        lua_newtable(L);
        lua_pushinteger(L, static_cast<lua_Integer>(walls.size()));
        lua_setfield(L, -2, "count");
        lua_pushstring(L, b.c_str());
        lua_setfield(L, -2, "backend");
        lua_pushstring(L, cur.c_str());
        lua_setfield(L, -2, "current");
        return 1;
    } catch (...) {}
    return 0;
}

int luaSet(lua_State* L) {
    try {
        const char* a = nullptr;
        try {
            a = lua_tostring(L, 1);
        } catch (...) { a = nullptr; }
        ::onSet(a ? a : "");
    } catch (...) {}
    return 0;
}
