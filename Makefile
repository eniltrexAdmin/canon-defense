SHELL=/bin/bash
PROJECT_DIRECTORY := $(shell pwd)
CFLAGS=-g
export CFLAGS
target:
	$(MAKE) -C target

local-start:
	go run ebiten/main.go

local-build:
	docker build -t game-builder -f cicd/Dockerfile .
	docker create --name game-builder-container game-builder ls -lah /app/
	docker cp game-builder-container:/app/tower-defense .
	docker rm -f game-builder-container

local-build-wasm:
	docker build -t game-builder -f cicd/Wasm.Dockerfile .
	docker create --name game-builder-container game-builder ls -lah /app/
	docker cp game-builder-container:/app/canon-defense.wasm html/
	docker cp game-builder-container:/usr/local/go/misc/wasm/wasm_exec.js html/
	docker rm -f game-builder-container

# Build the wasm with the local Go toolchain (no docker) and serve it on http://localhost:8080
BUILD_STAMP := $(shell date +%Y%m%d-%H%M)-$(shell git rev-parse --short HEAD 2>/dev/null)$(shell git diff --quiet HEAD 2>/dev/null || echo -dirty)
local-web:
	GOOS=js GOARCH=wasm go build -ldflags "-X canon-tower-defense/ebiten/constants.BuildStamp=$(BUILD_STAMP)" -o html/canon-defense.wasm ./ebiten
	@# Go >= 1.24 keeps wasm_exec.js in lib/wasm, older versions in misc/wasm.
	@# install (not cp) so the copy is writable: the Go toolchain files are read-only.
	@src="$$(go env GOROOT)/lib/wasm/wasm_exec.js"; [ -f "$$src" ] || src="$$(go env GOROOT)/misc/wasm/wasm_exec.js"; \
	install -m 644 "$$src" html/wasm_exec.js
	@echo "Serving on http://localhost:8080 (Ctrl+C to stop)"
	python3 local/dev_server.py 8080 html
