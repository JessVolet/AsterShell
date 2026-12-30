QMLTESTRUNNER ?= $(shell command -v qmltestrunner-qt6 2>/dev/null || command -v qmltestrunner 2>/dev/null || echo qmltestrunner)
PREFIX ?= /usr/local
DESTDIR ?=

.PHONY: build dev run test smoke quick-test real-library-test niri install uninstall vet shaders

QSB ?= qsb-qt6
shaders:
	$(QSB) --qt6 -o quickshell/Shaders/qsb/aqua.frag.qsb quickshell/Shaders/frag/aqua.frag

build:
	$(MAKE) -C core build

dev:
	$(MAKE) -C core dev

vet:
	$(MAKE) -C core vet

install:
	test -x core/bin/vshell
	install -D -m 755 core/bin/vshell "$(DESTDIR)$(PREFIX)/bin/vshell"
	install -d "$(DESTDIR)$(PREFIX)/lib/systemd/user"
	sed 's|@BINDIR@|$(PREFIX)/bin|g' assets/systemd/vshell.service > "$(DESTDIR)$(PREFIX)/lib/systemd/user/vshell.service"
	chmod 644 "$(DESTDIR)$(PREFIX)/lib/systemd/user/vshell.service"

uninstall:
	rm -f "$(DESTDIR)$(PREFIX)/bin/vshell" "$(DESTDIR)$(PREFIX)/lib/systemd/user/vshell.service"

run:
	./dev/run-shell.sh

niri:
	./dev/run-niri.sh

test:
	node --test tests/*.test.cjs
	python3 -m unittest discover -s tests -p '*_test.py'
	$(MAKE) -C core test


smoke:
	python3 tests/lock_gamepad_integration.py
	python3 tests/notification_integration.py
	python3 tests/gamepad_pipeline_smoke.py
	python3 tests/pam_integration.py
	python3 tests/dconsole_ipc_test.py
	python3 tests/library_manager_ipc_test.py
	python3 tests/state_migration_smoke.py
	python3 tests/library_artwork_smoke.py
	python3 tests/dux_theme_smoke.py
	python3 tests/palette_controller_smoke.py
	python3 tests/game_capture_smoke.py
	python3 tests/navigation_smoke.py
	python3 tests/home_controller_smoke.py
	python3 tests/library_controller_smoke.py
	python3 tests/system_center_smoke.py
	python3 tests/state_panel_smoke.py

# Runs Qt Quick input and artwork tests without a desktop session.
quick-test:
	env -u DISPLAY -u WAYLAND_DISPLAY QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic QT_QUICK_BACKEND=software $(QMLTESTRUNNER) -import tests/quick/imports -input tests/quick

# Requires Linux bubblewrap, Dconsole and Quickshell.
real-library-test:
	python3 tests/real_library_integration.py
