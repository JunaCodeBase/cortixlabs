BIN      := cortix
CMD      := ./cmd/cortix
GOFLAGS  :=

# Release version bumping.
#   BUMP    = patch (default) | minor | major   — which part to increment
#   VERSION = vX.Y.Z                             — explicit tag (overrides BUMP)
BUMP     ?= patch

.PHONY: build build-windows run test vet clean help release next-version

build:
	go build $(GOFLAGS) -o $(BIN) $(CMD)

build-windows:
	go build $(GOFLAGS) -o $(BIN).exe $(CMD)

run:
	go run $(CMD) $(ARGS)

test:
	go test ./...

vet:
	go vet ./...

clean:
	rm -f $(BIN) $(BIN).exe

# Print the next version that `make release` would create — no changes made.
next-version:
	@latest=$$(git tag -l 'v*' --sort=-v:refname | head -n1); \
	echo "Latest tag: $${latest:-none}"; \
	echo "Next tag:   $$($(MAKE) -s _compute-next)"

# Internal: compute the next version string from the latest tag + BUMP/VERSION.
_compute-next:
	@if [ -n "$(VERSION)" ]; then echo "$(VERSION)"; exit 0; fi; \
	latest=$$(git tag -l 'v*' --sort=-v:refname | head -n1); \
	if [ -z "$$latest" ]; then echo "v0.1.0"; exit 0; fi; \
	ver=$${latest#v}; \
	major=$$(echo $$ver | cut -d. -f1); \
	minor=$$(echo $$ver | cut -d. -f2); \
	patch=$$(echo $$ver | cut -d. -f3); \
	case "$(BUMP)" in \
		major) major=$$((major+1)); minor=0; patch=0;; \
		minor) minor=$$((minor+1)); patch=0;; \
		patch) patch=$$((patch+1));; \
		*) echo "invalid BUMP=$(BUMP) (use patch|minor|major)" >&2; exit 1;; \
	esac; \
	echo "v$$major.$$minor.$$patch"

# Tag the current commit and push it — GitHub Actions then builds the release.
#   make release                 v0.1.3 -> v0.1.4   (patch, default)
#   make release BUMP=minor      v0.1.3 -> v0.2.0
#   make release BUMP=major      v0.1.3 -> v1.0.0
#   make release VERSION=v1.2.3  explicit tag
release:
	@if [ -n "$$(git status --porcelain)" ]; then \
		echo "error: working tree not clean — commit or stash changes first"; exit 1; \
	fi; \
	next=$$($(MAKE) -s _compute-next) || exit 1; \
	if git rev-parse "$$next" >/dev/null 2>&1; then \
		echo "error: tag $$next already exists"; exit 1; \
	fi; \
	echo "Releasing $$next ..."; \
	git tag -a "$$next" -m "release $$next"; \
	git push origin "$$next"; \
	echo "Pushed $$next — GitHub Actions is now building the release."

help:
	@echo "make build              Build for Linux/macOS  → ./cortix"
	@echo "make build-windows      Build for Windows      → cortix.exe"
	@echo "make run ARGS='...'     Run without building   → go run ./cmd/cortix ..."
	@echo "make test               Run all tests"
	@echo "make vet                Run go vet"
	@echo "make clean              Remove built binaries"
	@echo "make next-version       Show the next release tag (no changes)"
	@echo "make release            Tag + push next patch version (v0.1.3 -> v0.1.4)"
	@echo "make release BUMP=minor Tag + push next minor version (v0.1.3 -> v0.2.0)"
	@echo "make release BUMP=major Tag + push next major version (v0.1.3 -> v1.0.0)"
	@echo "make release VERSION=v1.2.3  Tag + push an explicit version"
