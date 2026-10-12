#pragma once

#include <string>

// Config accessors with null-handle guards (config may not be ready yet).
std::string cfgFolder();
std::string validatedFit();
