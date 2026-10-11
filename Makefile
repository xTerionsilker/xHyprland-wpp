CXX ?= g++
TARGET = wallswitcher.so
SRC = $(wildcard src/*.cpp)

# Flags for a Hyprland plugin: shared, PIC, C++23
CXXFLAGS = -shared -fPIC --no-gnu-unique -std=c++23 -O2 -Wall -Wextra
INCLUDES = -I/usr/include/hyprland

# Under hyprpm the headers are nearby, pick up pkg-config when available
PKG_CFLAGS := $(shell pkg-config --cflags hyprland 2>/dev/null)
ifneq ($(PKG_CFLAGS),)
  INCLUDES = $(PKG_CFLAGS)
endif

all: $(TARGET)

$(TARGET): $(SRC) src/*.hpp src/version.hpp
	$(CXX) $(CXXFLAGS) $(INCLUDES) $(SRC) -o $(TARGET)

clean:
	rm -f $(TARGET)

.PHONY: all clean
