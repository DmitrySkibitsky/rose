#!/usr/bin/env bash
# The tests CI runs on Windows and macOS (docs/development.md#ci): every
# package's, but for an app's test/app. Those tests build the whole workspace as it is on Linux,
# take more than half of the time, and run on Linux.
set -euo pipefail
cd "$(dirname "$0")/.."

# The longest, rosebase on macOS, takes up to seven minutes, and the step has fifteen. A test that blocks its thread is past the test
# runner's own timeouts, and a job out of time leaves no log.
limit=${TEST_LIMIT_SECONDS:-660}
work=$(mktemp -d)
# Flutter on Windows does not know Git Bash's paths.
[[ $(uname) != MINGW* ]] || work=$(cygpath -m "$work")
trap 'rm -rf "$work"' EXIT

# Names the test files of a JSON report that did not end, with the test each one is in.
unfinished() {
  jq -Rrn '
    [inputs | fromjson?] as $events
    | [$events[] | select(.type == "testDone") | .testID] as $done
    | [$events[] | select(.type == "testStart") | .test] as $tests
    | ($events[] | select(.type == "group" and .group.parentID == null) | .group) as $all
    | [$tests[] | select(.suiteID == $all.suiteID)] as $started
    | [$started[] | select(.id | IN($done[]))] as $ended
    | select(($ended | length) < $all.testCount)
    | ($events[] | select(.type == "suite" and .suite.id == $all.suiteID) | .suite.path) as $path
    | "\($path): \($ended | length) of \($all.testCount) ended; running: "
      + ([$started[] | select(.id | IN($done[]) | not) | .name] | join(", "))
      + "; last ended: \($ended[-1].name // "none")"
  ' "$1"
}

kill_tests() {
  if [[ $(uname) == MINGW* ]]; then
    taskkill //F //IM flutter_tester.exe || true
    taskkill //F //IM dart.exe || true
    taskkill //F //IM dartvm.exe || true
  else
    pkill -KILL flutter_tester || true
  fi
}

# Runs `flutter test` with the arguments. Its output goes through a file: a process that cannot
# be killed would hold the job's own output open.
run_tests() {
  local pid waited=0 status=0
  : > "$work/report.json"
  flutter test --file-reporter "json:$work/report.json" "$@" > "$work/output" 2>&1 < /dev/null &
  pid=$!
  while kill -0 "$pid" 2> /dev/null; do
    if ((waited >= limit)); then
      cat "$work/output"
      echo "FAILED: the tests did not end in $limit seconds" >&2
      unfinished "$work/report.json" >&2 || true
      kill_tests
      return 1
    fi
    sleep 1
    waited=$((waited + 1))
  done
  wait "$pid" || status=$?
  cat "$work/output"
  return "$status"
}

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
  (cd "$package" && run_tests "${tests[@]}") || failed=1
done
exit $failed
