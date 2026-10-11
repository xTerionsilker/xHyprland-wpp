PLUGIN_NAME = xHyprland-wpp

# Else exist specifically for clang
ifeq ($(CXX),g++)
    EXTRA_FLAGS = --no-gnu-unique
else
    EXTRA_FLAGS =
endif

CXXFLAGS ?= -O2
CXXFLAGS += -shared -fPIC -std=c++2b $(EXTRA_FLAGS)

SRC = src/main.cpp
OUT = $(PLUGIN_NAME).so

PKGS = pixman-1 libdrm hyprland pangocairo libinput libudev wayland-server xkbcommon

all:
	$(CXX) $(CXXFLAGS) $(LDFLAGS) $(SRC) -o $(OUT) `pkg-config --cflags $(PKGS)`

clean:
	rm -f ./$(OUT)

install: all
	mkdir -p $(HOME)/.local/share/hyprload/plugins/bin
	cp $(OUT) $(HOME)/.local/share/hyprload/plugins/bin/

.PHONY: all clean install
