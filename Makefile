APP = Xkb22.app
CLI = $(APP)/Contents/MacOS/xkb22cli

$(CLI): xkb22cli.c
	mkdir -p $(APP)/Contents/MacOS
	xcrun clang -Wall -Wextra -framework Carbon -o $@ xkb22cli.c

$(APP)/Contents/MacOS/Xkb22: main.m Info.plist Xkb22.icns $(CLI)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	xcrun clang -Wall -Wextra -framework Foundation -framework Carbon -framework CoreGraphics -o $@ main.m
	cp Info.plist $(APP)/Contents/Info.plist
	cp Xkb22.icns $(APP)/Contents/Resources/Xkb22.icns
	# shortcut: ad-hoc signature changes every rebuild, use a stable signing identity when the Input Monitoring grant must survive rebuilds
	codesign --force --sign - $(CLI)
	codesign --force --sign - $(APP)

check: $(CLI)
	inst=$$(mktemp); all=$$(mktemp); $(CLI) installed > $$inst && awk 'BEGIN { n = 0; stars = 0 } { n++; if ($$0 !~ /^(\*| ) [^ ]+$$/) exit 1; if (substr($$0, 1, 1) == "*") stars++ } END { if (n < 1 || stars != 1) exit 1 }' $$inst && test "$$($(CLI))" = "$$(awk '/^\*/ { print substr($$0, 3); exit }' $$inst)" && $(CLI) all > $$all && awk 'NR==FNR { want[substr($$0, 3)] = 1; next } { if ($$0 !~ /^(\*| )(\+| ) [^ ]+$$/) exit 1; if (substr($$0, 1, 1) == "*") stars++; if (substr($$0, 2, 1) == "+") on[substr($$0, 4)] = 1 } END { if (stars != 1) exit 1; for (id in want) if (!on[id]) exit 1; for (id in on) if (!want[id]) exit 1 }' $$inst $$all && test "$$($(CLI))" = "$$(awk '/^\*/ { print substr($$0, 4); exit }' $$all)"; status=$$?; rm -f $$inst $$all; exit $$status
	old=$$($(CLI)); other=$$($(CLI) installed | awk '$$0 !~ /^\*/ { print substr($$0, 3); exit }'); test -n "$$other" && $(CLI) "$$other" && test "$$($(CLI))" = "$$other"; status=$$?; $(CLI) "$$old"; test $$status -eq 0 && test "$$($(CLI))" = "$$old"
	$(CLI) no.such.layout; test $$? -eq 1

.PHONY: install uninstall check

install: $(APP)/Contents/MacOS/Xkb22
	test -n "$(HOME)" && test -n "$(APP)"
	mkdir -p "$(HOME)/Applications"
	rm -rf "$(HOME)/Applications/$(APP)"
	ditto "$(APP)" "$(HOME)/Applications/$(APP)"
	ln -sfn "$(HOME)/Applications/$(APP)/Contents/MacOS/xkb22cli" /usr/local/bin/xkb22cli

uninstall:
	test -n "$(HOME)" && test -n "$(APP)"
	if [ -L /usr/local/bin/xkb22cli ]; then rm /usr/local/bin/xkb22cli; fi
	rm -rf "$(HOME)/Applications/$(APP)"
