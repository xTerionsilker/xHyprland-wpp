CXX ?= g++
TARGET = wallswitcher.so
SRC = src/main.cpp

# Флаги для Hyprland-плагина: shared, PIC, C++23
CXXFLAGS = -shared -fPIC --no-gnu-unique -std=c++23 -O2 -Wall -Wextra
INCLUDES = -I/usr/include/hyprland

# При сборке через hyprpm заголовки уже лежат рядом, подхватим pkg-config если есть
PKG_CFLAGS := $(shell pkg-config --cflags hyprland 2>/dev/null)
ifneq ($(PKG_CFLAGS),)
  INCLUDES = $(PKG_CFLAGS)
endif

all: $(TARGET)

$(TARGET): $(SRC) src/version.hpp
	$(CXX) $(CXXFLAGS) $(INCLUDES) $(SRC) -o $(TARGET)

clean:
	rm -f $(TARGET)

.PHONY: all clean
