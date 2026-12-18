.DEFAULT_GOAL := help

# The app that build, run, benchmark and dist targets work on: a directory under apps/.
APP ?= rosebase
APP_DIR := apps/$(APP)
# Every package of the workspace (docs/architecture/006-app-family.md).
PACKAGES := $(wildcard apps/* packages/*)
# Dataset for `make bench`: index into `presets` in apps/rosebase/lib/app/grid_lab_page.dart.
PRESET ?= 1
# The app's pubspec.yaml version without the build number.
APP_VERSION = $(shell sed -n 's/^version: *\([^+ ]*\).*$$/\1/p' $(APP_DIR)/pubspec.yaml)
DIST_NAME = $(APP)-$(APP_VERSION)-linux-x64
DEMO_DB := $(CURDIR)/build/demo.sqlite

.PHONY: help format format-check analyze test l10n-check pigeon check build run dev run-demo lab bench bench-editor screenshot demo-db pg-start pg-stop pg-demo mariadb-start mariadb-stop mariadb-demo ssh-start ssh-stop icon icon-leopard release dist packages package-test sync-alpha

help: ## List targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-13s %s\n", $$1, $$2}'

# The values an app is built with, when it has any (docs/development.md#build-values).
DEFINES = $(if $(wildcard $(APP_DIR)/config/build.json),--dart-define-from-file=config/build.json)

format: ## Format Dart code
	dart format $(PACKAGES)

format-check: ## Fail if Dart code is not formatted
	dart format --output=none --set-exit-if-changed $(PACKAGES)

analyze: ## Static analysis, infos included
	dart analyze --fatal-infos

test: ## Unit and widget tests of every package; server tests run when ROSEBASE_PG / ROSEBASE_MARIADB / ROSEBASE_SSH are set; COVERAGE=1 writes <package>/coverage/lcov.info
	@set -e; for package in $(PACKAGES); do \
	  if [ -d $$package/test ]; then echo "== $$package"; (cd $$package && flutter test $(if $(COVERAGE),--coverage) $$(test -f config/build.json && echo --dart-define-from-file=config/build.json)); fi; \
	done

pigeon: ## Regenerate the shell's platform messages (packages/rose_shell/pigeons/messages.dart)
	cd packages/rose_shell && dart run pigeon --input pigeons/messages.dart && dart format lib/src/messages.g.dart

l10n-check: ## Fail if the generated localizations differ from the ARB files
	cd apps/rosebase && flutter gen-l10n
	cd packages/rose_ui && flutter gen-l10n
	git diff --exit-code -- apps/rosebase/lib/l10n packages/rose_ui/lib/l10n

check: format-check analyze l10n-check test ## Everything CI checks, except the Linux and Nix builds

build: ## Profile build of the Linux app (APP=rosebase)
	cd $(APP_DIR) && flutter build linux --profile $(DEFINES)

sync-alpha: ## After alpha's pull request is merged: reset alpha to main and force-push it (CONTRIBUTING.md#workflow)
	tool/sync-alpha.sh

release: ## Cut a release of APP: make release APP=rosebase VERSION=0.2.0-alpha.1 (docs/development.md#releases)
	@test -n "$(VERSION)" || { echo 'VERSION=<version> is required'; exit 1; }
	tool/release.sh prepare "$(APP)" "$(VERSION)"

dist: ## Release build packed into build/dist/<app>-<version>-linux-x64.tar.gz, with its SHA-256
	cd $(APP_DIR) && flutter build linux --release $(DEFINES)
	rm -rf build/dist && mkdir -p build/dist
	tar -C $(APP_DIR)/build/linux/x64/release --transform 's,^bundle,$(DIST_NAME),' -czf build/dist/$(DIST_NAME).tar.gz bundle
	cd build/dist && sha256sum $(DIST_NAME).tar.gz > $(DIST_NAME).tar.gz.sha256

packages: ## Pack the bundle `make dist` built as a deb, an AppImage and a Flatpak in build/dist (on Ubuntu or Debian)
	tool/package.sh "$(APP)" "$(APP_VERSION)" $(APP_DIR)/build/linux/x64/release/bundle build/dist/$(DIST_NAME)

package-test: ## Install and start the packages from build/dist on clean distributions, in Docker
	tool/package-test.sh "$(APP)" build/dist/$(DIST_NAME)

run: ## Run the app in profile mode (APP=rosebase)
	cd $(APP_DIR) && flutter run --profile -d linux $(DEFINES)

dev: ## Run the app in debug mode with hot reload (r in the terminal, or kill -USR1 $$(cat build/flutter.pid))
	@mkdir -p build
	cd $(APP_DIR) && flutter run -d linux --pid-file $(CURDIR)/build/flutter.pid $(DEFINES)

run-demo: build/demo.sqlite ## Run rosebase on the demo database
	cd apps/rosebase && flutter run --profile -d linux --dart-define-from-file=config/build.json --dart-entrypoint-args $(DEMO_DB)

lab: ## Run rosebase's grid lab (synthetic data, statistics, benchmark button)
	cd apps/rosebase && flutter run --profile -d linux --dart-define-from-file=config/build.json --dart-define=ROSEBASE_LAB=true

bench: ## Scripted scroll benchmark in rosebase (opens a window, prints a report)
	cd apps/rosebase && flutter build linux --profile --dart-define-from-file=config/build.json --dart-define=ROSEBASE_AUTOBENCH=true --dart-define=ROSEBASE_PRESET=$(PRESET)
	apps/rosebase/build/linux/x64/profile/bundle/rosebase

bench-editor: ## SQL editor benchmark on a 10,000-line script (opens a window)
	cd apps/rosebase && flutter build linux --profile --dart-define-from-file=config/build.json --dart-define=ROSEBASE_EDITOR_BENCH=true
	apps/rosebase/build/linux/x64/profile/bundle/rosebase

screenshot: build/demo.sqlite ## The README's screenshot of rosebase in a virtual X server (docs/assets/rosebase.png); starts the demo servers
	cd apps/rosebase && flutter build linux --profile --dart-define-from-file=config/build.json
	tool/screenshot.sh

demo-db: ## Generate the demo SQLite database (build/demo.sqlite)
	@mkdir -p build
	cd apps/rosebase && dart run tool/make_demo_db.dart $(DEMO_DB)

build/demo.sqlite:
	@mkdir -p build
	cd apps/rosebase && dart run tool/make_demo_db.dart $(DEMO_DB)

pg-start: ## Start a local PostgreSQL (build/pg); prints the URL for ROSEBASE_PG
	tool/pg.sh start

pg-stop: ## Stop the local PostgreSQL
	tool/pg.sh stop

pg-demo: ## Load the PostgreSQL demo database (needs pg-start)
	tool/pg.sh demo

mariadb-start: ## Start a local MariaDB (build/mariadb); prints the URL for ROSEBASE_MARIADB
	tool/mariadb.sh start

mariadb-stop: ## Stop the local MariaDB
	tool/mariadb.sh stop

mariadb-demo: ## Load the MariaDB demo database (needs mariadb-start)
	tool/mariadb.sh demo

ssh-start: ## Start a local SSH server (build/sshd) for the tunnel tests; prints the URL for ROSEBASE_SSH
	tool/sshd.sh start

ssh-stop: ## Stop the local SSH server
	tool/sshd.sh stop

icon: ## Render rosebase's icon from its layers (apps/rosebase/assets/icon) to build/icon and its app_icon.png
	tool/icon/build.sh

icon-leopard: ## Import a leopard picture into the icon layers: make icon-leopard SRC=picture.png AXIS=<nose x>
	@test -n "$(SRC)" || { echo 'SRC=<picture> is required'; exit 1; }
	python3 tool/icon/import_leopard.py "$(SRC)" $(if $(AXIS),--axis $(AXIS))
