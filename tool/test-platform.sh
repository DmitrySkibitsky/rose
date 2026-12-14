#!/usr/bin/env bash
# The tests CI runs on Windows and macOS (docs/development.md#ci): every
# package's, but for an app's test/app. Those tests build the whole workspace as it is on Linux,
# take more than half of the time, and run on Linux.
set -euo pipefail
cd "$(dirname "$0")/.."

failed=0
for package in apps/* packages/*; do
  [[ -d $package/test ]] || continue
  tests=(test)
  if [[ -d $package/test/app ]]; then
    tests=()
    for entry in "$package"/test/*; do
      [[ $entry != "$package/test/app" ]] || continue
      # Flutter refuses a directory without tests.
      [[ -n $(find "$entry" -name '*_test.dart') ]] || continue
      tests+=("${entry#"$package/"}")
    done
  fi
  # The values the app is built with (docs/development.md#build-values).
  [[ -f $package/config/build.json ]] && tests+=(--dart-define-from-file=config/build.json)
  echo "== $package: ${tests[*]}"
  (cd "$package" && flutter test "${tests[@]}") || failed=1
done
exit $failed
