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
	inst=$$(mktemp); all=$$(mktemp); ./xkb22 installed > $$inst && awk 'BEGIN { n = 0; stars = 0 } { n++; if ($$0 !~ /^(\*| ) [^ ]+$$/) exit 1; if (substr($$0, 1, 1) == "*") stars++ } END { if (n < 1 || stars != 1) exit 1 }' $$inst && test "$$(./xkb22)" = "$$(awk '/^\*/ { print substr($$0, 3); exit }' $$inst)" && ./xkb22 all > $$all && awk 'NR==FNR { want[substr($$0, 3)] = 1; next } { if ($$0 !~ /^(\*| )(\+| ) [^ ]+$$/) exit 1; if (substr($$0, 1, 1) == "*") stars++; if (substr($$0, 2, 1) == "+") on[substr($$0, 4)] = 1 } END { if (stars != 1) exit 1; for (id in want) if (!on[id]) exit 1; for (id in on) if (!want[id]) exit 1 }' $$inst $$all && test "$$(./xkb22)" = "$$(awk '/^\*/ { print substr($$0, 4); exit }' $$all)"; status=$$?; rm -f $$inst $$all; exit $$status
	old=$$(./xkb22); other=$$(./xkb22 installed | awk '$$0 !~ /^\*/ { print substr($$0, 3); exit }'); test -n "$$other" && ./xkb22 "$$other" && test "$$(./xkb22)" = "$$other"; status=$$?; ./xkb22 "$$old"; test $$status -eq 0 && test "$$(./xkb22)" = "$$old"
	./xkb22 no.such.layout; test $$? -eq 1

.PHONY: install uninstall check

install: $(APP)/Contents/MacOS/Xkb22
	test -n "$(HOME)" && test -n "$(APP)"
	mkdir -p "$(HOME)/Applications"
	rm -rf "$(HOME)/Applications/$(APP)"
	ditto "$(APP)" "$(HOME)/Applications/$(APP)"

uninstall:
	test -n "$(HOME)" && test -n "$(APP)"
	rm -rf "$(HOME)/Applications/$(APP)"
