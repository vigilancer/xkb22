APP = Xkb22.app

$(APP)/Contents/MacOS/Xkb22: main.m Info.plist
	mkdir -p $(APP)/Contents/MacOS
	xcrun clang -Wall -Wextra -framework Foundation -framework Carbon -framework CoreGraphics -o $@ main.m
	cp Info.plist $(APP)/Contents/Info.plist
	# shortcut: ad-hoc signature changes every rebuild, use a stable signing identity when the Input Monitoring grant must survive rebuilds
	codesign --force --sign - $(APP)
