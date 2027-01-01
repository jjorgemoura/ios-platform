# Monorepo: no root Package.swift. Every package under Packages/ is built and tested on its own.
WORKSPACE := $(firstword $(wildcard *.xcworkspace))
# A folder without a manifest is a leftover, such as the .build of a renamed package.
PACKAGES  := $(patsubst %/Package.swift,%,$(sort $(wildcard Packages/*/Package.swift)))
# Not the whole package folder: its .build holds generated code that fails the lint.
SOURCES   := $(wildcard $(foreach p,$(PACKAGES),$(p)/Package.swift $(p)/Sources $(p)/Tests)) Apps
APPS      := $(sort $(wildcard Apps/*/*.xcodeproj))
PLATFORM  ?= iOS
# The platforms `make check` builds the apps for.
APP_PLATFORMS ?= iOS macOS
# Xcode asks a person to trust each macro, which a command line can't do.
XCFLAGS   := -skipMacroValidation -quiet

.DEFAULT_GOAL := lint
.PHONY: check ci format lint lint-xcode analyse test build build-apps demo

# Run before pushing: CI does not start by itself (CI-5).
check: lint test
	@for p in $(APP_PLATFORMS); do $(MAKE) --no-print-directory build-apps PLATFORM=$$p || exit 1; done

# Start CI on the current branch. It costs paid minutes and tests what is on GitHub, so push first.
ci:
	@branch=$$(git branch --show-current); \
	remote=$$(git ls-remote origin "refs/heads/$$branch" | cut -f1); \
	if [ "$$remote" != "$$(git rev-parse HEAD)" ]; then \
		echo "error: push $$branch first, CI tests the commit on GitHub"; exit 1; \
	fi; \
	gh workflow run ci.yml --ref "$$branch"

format:
	swift format --in-place --recursive $(SOURCES)

lint:
	swift format lint --strict --recursive $(SOURCES)
	swiftlint --strict --no-cache --quiet $(SOURCES)

lint-xcode:
	@if command -v swiftlint >/dev/null; then \
		swiftlint lint $(SOURCES); \
	else \
		echo "warning: SwiftLint not installed, skipping"; \
	fi

# Analyzer rules need a compiler log from a clean build, so this is slow.
analyse:
	@for p in $(PACKAGES); do \
		rm -rf $$p/.build/analyse && mkdir -p $$p/.build; \
		swift build --package-path $$p --scratch-path $$p/.build/analyse -v > $$p/.build/analyse.log 2>&1 \
			|| { tail -20 $$p/.build/analyse.log; exit 1; }; \
		swiftlint analyze --compiler-log-path $$p/.build/analyse.log; \
	done

test:
	@for p in $(PACKAGES); do \
		echo "==> $$p"; \
		swift test --package-path $$p -Xswiftc -warnings-as-errors || exit 1; \
	done

# Build every package for one platform: make build PLATFORM=macOS
# Xcode gives a package with several products a `<name>-Package` scheme that builds all of them, and
# a package with one product only `<name>`. The workspace doesn't show the first, so build in place.
build:
	@for p in $(PACKAGES); do \
		echo "==> $$p ($(PLATFORM))"; \
		name=$$(basename $$p); \
		(cd $$p && \
			schemes=$$(xcodebuild -list) && \
			if echo "$$schemes" | grep -q "^ *$$name-Package$$"; then scheme=$$name-Package; else scheme=$$name; fi && \
			xcodebuild build -scheme $$scheme -destination 'generic/platform=$(PLATFORM)' $(XCFLAGS)) || exit 1; \
	done

# Build every app for one platform, without signing: make build-apps PLATFORM=macOS
# Goes through the workspace, because that is where an app finds the local packages.
build-apps:
	@for a in $(APPS); do \
		echo "==> $$a ($(PLATFORM))"; \
		xcodebuild build -workspace $(WORKSPACE) -scheme $$(basename $$a .xcodeproj) \
			-destination 'generic/platform=$(PLATFORM)' CODE_SIGNING_ALLOWED=NO $(XCFLAGS) || exit 1; \
	done

demo:
	open $(WORKSPACE)
