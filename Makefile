.DEFAULT_GOAL := help

# Dataset for `make bench`: index into `presets` in lib/app/grid_lab_page.dart.
PRESET ?= 1
BUNDLE := build/linux/x64/profile/bundle/wingbase

.PHONY: help format format-check analyze test check build run bench demo-db

help: ## List targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-13s %s\n", $$1, $$2}'

format: ## Format Dart code
	dart format lib test tool

format-check: ## Fail if Dart code is not formatted
	dart format --output=none --set-exit-if-changed lib test tool

analyze: ## Static analysis, infos included
	dart analyze --fatal-infos

test: ## Unit and widget tests
	flutter test

check: format-check analyze test ## Everything CI checks, except the Linux build

build: ## Profile build of the Linux app
	flutter build linux --profile

run: ## Run the app in profile mode
	flutter run --profile -d linux

bench: ## Scripted scroll benchmark (opens a window, prints a report)
	flutter build linux --profile --dart-define=WINGBASE_AUTOBENCH=true --dart-define=WINGBASE_PRESET=$(PRESET)
	$(BUNDLE)

demo-db: ## Generate the demo SQLite database (build/demo.sqlite)
	dart run tool/make_demo_db.dart build/demo.sqlite
