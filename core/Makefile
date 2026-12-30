BINARY := bin/vshell
SHELL_SRC := ../quickshell
EMBED_DIR := internal/shellembed/dist
GO_TOOLCHAIN ?= go1.27.3
QTRUNTIME ?= auto
GO := env GOTOOLCHAIN=$(GO_TOOLCHAIN) go
TAGS := withshell
ifeq ($(QTRUNTIME),1)
TAGS := withshell,withqtruntime
endif
ifeq ($(QTRUNTIME),auto)
TAGS := withshell,withqtruntime
endif

.PHONY: build dev sync-shell qtruntime test vet
build: sync-shell
ifeq ($(QTRUNTIME),1)
build: qtruntime
endif
ifeq ($(QTRUNTIME),auto)
	test -f internal/qtruntimeembed/lib/libdux-qt-runtime.so.0 || { echo "Falta runtime Qt. Usa make build QTRUNTIME=1 o make dev."; exit 1; }
endif
	mkdir -p bin
	$(GO) build -tags '$(TAGS)' -o $(BINARY) ./cmd/vshell

dev:
	mkdir -p bin
	$(GO) build -o $(BINARY) ./cmd/vshell

sync-shell:
	test -f $(SHELL_SRC)/shell.qml
	rm -rf -- $(EMBED_DIR)
	mkdir -p $(EMBED_DIR)
	tar -C $(SHELL_SRC) --exclude='__pycache__' --exclude='*.pyc' --exclude='.qmlls.ini' -chf - . | tar -C $(EMBED_DIR) -xf -
	cd $(EMBED_DIR) && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum | cut -c1-16 > .dankrev

qtruntime:
	../dev/build-dux-runtime.sh

test:
	$(GO) test ./...

vet:
	$(GO) vet ./...
