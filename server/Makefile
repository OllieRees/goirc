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

.PHONY: all build run test test-race test-integration fuzz vet lint fmt check clean

all: check build

## Build the main ircd binary
build:
	@mkdir -p $(BUILD_DIR)
	CGO_ENABLED=0 go build $(GOFLAGS) -ldflags "$(LDFLAGS)" -o $(BUILD_DIR)/$(BINARY_NAME) $(PKG_MAIN)

## Run the server locally with default/dev flags
run:
	go run $(PKG_MAIN) -config ./deploy/config.example.toml

## Fast unit tests (matching the package-local *_test.go layout)
test:
	go test -v ./internal/...

test-coverage:
	go test -v -coverprofile=./cover.out -covermode=atomic -coverpkg=./...

## Race-detector suite for engine, channel, and netio concurrency
test-race:
	go test -race -count=1 ./internal/...

## Integration tests against real TCP/TLS framing
test-integration:
	go test -race -v -tags=integration ./test/integration/...

## Fuzz the pure wire parser in internal/irc
fuzz:
	go test ./internal/irc -fuzz=FuzzParse -fuzztime=$(FUZZ_TIME)

## Static checks and formatting verification
fmt:
	gofmt -s -w .

vet:
	go vet ./...

lint:
	@if command -v golangci-lint >/dev/null 2>&1; then \
		golangci-lint run ./...; \
	else \
		echo "golangci-lint not installed; skipping"; \
	fi

check: vet lint
	@test -z "$$(gofmt -l .)" || { echo "Run 'make fmt' first"; gofmt -l .; exit 1; }

clean:
	rm -rf $(BUILD_DIR) coverage.out