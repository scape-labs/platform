# Top-level Makefile for the scape-labs platform monorepo.
#
# TODO: wire per-module targets. Today this just delegates to the inner
# Makefiles (kit/, dsl/) and exposes placeholder top-level targets.

.PHONY: build test lint generate clean help

help:
	@echo "platform monorepo — available targets:"
	@echo "  build      compile every Go module"
	@echo "  test       run all tests"
	@echo "  lint       run golangci-lint"
	@echo "  generate   regenerate protos + codegen outputs"
	@echo "  clean      remove build artefacts"

build:
	@echo "TODO: build kit/, dsl/, codegen/ in dependency order"

test:
	@echo "TODO: run go test ./... across every module"

lint:
	golangci-lint run ./...

generate:
	@echo "TODO: buf generate && go generate ./..."

clean:
	rm -rf bin/ dist/ coverage.out
