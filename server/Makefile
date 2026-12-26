SHELL := /bin/sh

BINARY_NAME := goirc-server
BUILD_DIR   := bin
PKG_MAIN    := ./cmd

VERSION     ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
COMMIT      ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo none)
BUILD_DATE  ?= $(shell date -u +%Y-%m-%dT%H:%M:%SZ)
LDFLAGS     := -s -w \
	-X main.version=$(VERSION) \
	-X main.commit=$(COMMIT) \
	-X main.buildDate=$(BUILD_DATE)

GOFLAGS     ?=
FUZZ_TIME   ?= 30s

.PHONY: all build run fmt lint check clean

all: check build

## Build the main ircd binary
build:
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=0 go build $(GOFLAGS) -ldflags "$(LDFLAGS)" -o $(BUILD_DIR)/$(BINARY_NAME) $(PKG_MAIN)

## Static checks and formatting verification
fmt:
	gofmt -s -w .

vet:
	go vet ./...

lint:
	golangci-lint run ./...

check: vet lint
	@test -z "$$(gofmt -l .)" || { echo "Run 'make fmt' first"; gofmt -l .; exit 1; }

clean:
	rm -rf $(BUILD_DIR) coverage.out