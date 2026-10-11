#pragma once

extern "C" {
#include <lua.h>
}

// Lua API for lua config: hl.plugin.wallswitcher.*
// V2 dispatchers are invisible to hl.dispatch, so every dispatcher is
// duplicated here. Each function is noexcept-guarded.
int luaNext(lua_State* L);
int luaPrev(lua_State* L);
int luaRandom(lua_State* L);
int luaMenu(lua_State* L);
int luaCurrent(lua_State* L);
int luaInfo(lua_State* L);
int luaSet(lua_State* L);
