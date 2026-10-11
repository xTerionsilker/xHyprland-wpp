#include "globals.hpp"

HANDLE PHANDLE = nullptr;
bool   G_EXITING = false;

SP<Config::Values::CStringValue> C_FOLDER;
SP<Config::Values::CStringValue> C_BACKEND;
SP<Config::Values::CStringValue> C_FIT;
SP<Config::Values::CStringValue> C_TRANSITION;
SP<Config::Values::CFloatValue>  C_DURATION;
SP<Config::Values::CIntValue>    C_FPS;
SP<Config::Values::CBoolValue>   C_RECURSIVE;
SP<Config::Values::CBoolValue>   C_NOTIFY;
SP<Config::Values::CStringValue> C_MENU_CMD;
SP<Config::Values::CStringValue> C_MPV_OPTS;
