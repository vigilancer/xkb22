xkb-layout-switcher: main.m
	xcrun clang -Wall -Wextra -framework Foundation -framework Carbon -o $@ $<
