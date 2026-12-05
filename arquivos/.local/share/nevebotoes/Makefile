CXXFLAGS ?= -O2
FLAGS = -shared -fPIC -std=c++2b --no-gnu-unique -Wno-narrowing

nevebotoes.so: main.cpp
	$(CXX) $(CXXFLAGS) $(FLAGS) $$(pkg-config --cflags cairo pixman-1 libdrm hyprland libinput libudev wayland-server xkbcommon) $< -o $@.novo && mv $@.novo $@
