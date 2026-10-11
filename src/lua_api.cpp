#include "lua_api.hpp"
#include "dispatchers.hpp"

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
    (void)L;
    try {
        ::onCurrent("");
    } catch (...) {}
    return 0;
}

int luaInfo(lua_State* L) {
    (void)L;
    try {
        ::onInfo("");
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
