APP = Xkb22.app

$(APP)/Contents/MacOS/Xkb22: main.m Info.plist
	mkdir -p $(APP)/Contents/MacOS
	xcrun clang -Wall -Wextra -framework Foundation -framework Carbon -framework CoreGraphics -o $@ main.m
	cp Info.plist $(APP)/Contents/Info.plist
	# shortcut: ad-hoc signature changes every rebuild, use a stable signing identity when the Input Monitoring grant must survive rebuilds
	codesign --force --sign - $(APP)

xkb22: xkb22.c
	xcrun clang -Wall -Wextra -framework Carbon -o $@ xkb22.c

check: xkb22
	./xkb22 | awk 'BEGIN { n = 0; stars = 0 } { n++; if ($$0 !~ /^(\*| ) [^ ]+  /) exit 1; if (substr($$0, 1, 1) == "*") stars++ } END { if (n < 1 || stars != 1) exit 1 }'

.PHONY: install uninstall check

install: $(APP)/Contents/MacOS/Xkb22
	test -n "$(HOME)" && test -n "$(APP)"
	mkdir -p "$(HOME)/Applications"
	rm -rf "$(HOME)/Applications/$(APP)"
	ditto "$(APP)" "$(HOME)/Applications/$(APP)"

uninstall:
	test -n "$(HOME)" && test -n "$(APP)"
	rm -rf "$(HOME)/Applications/$(APP)"
