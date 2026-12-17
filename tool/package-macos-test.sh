#!/usr/bin/env bash
# Installs the app from the disk image of tool/package-macos.sh, then checks on the real window
# what rose_shell's macOS plugin does (docs/development.md#macos): the window is shown, keeps its
# place and zoomed state between starts, and has a smallest size.
#
#   tool/package-macos-test.sh <disk image> <screenshot directory>
#
# Moving another app's window takes the Accessibility permission, which GitHub's runners have.
set -euo pipefail

image=$1
screenshots=$2
work=$(mktemp -d)
mkdir -p "$screenshots"

hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/image" "$image"
ditto "$work/image/"*.app "$work/app.app"
hdiutil detach -quiet "$work/image"
name=$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$work/app.app/Contents/Info.plist")

check() { # <what> <expected> <seen>
  [[ $2 == "$3" ]] || { echo "FAILED: $1 (expected $2, got $3)" >&2; exit 1; }
  echo "ok: $1"
}

tell() {
  osascript -e "tell application \"System Events\" to tell process \"$name\" to $1"
}

place() {
  tell 'get {position, size} of window 1' | tr -d ' '
}

start() {
  open -n "$work/app.app"
  for _ in $(seq 60); do
    if tell 'count windows' 2> /dev/null | grep -q '^[1-9]'; then
      # The window is put in its place, then shown, once the app's code runs.
      sleep 5
      return
    fi
    sleep 1
  done
  echo "FAILED: $name shows no window" >&2
  exit 1
}

# As the user closes it; the app saves the last changes first.
stop() {
  tell 'click (first button of window 1 whose subrole is "AXCloseButton")' > /dev/null
  for _ in $(seq 30); do
    pgrep -x "$name" > /dev/null || return 0
    sleep 0.5
  done
  echo "FAILED: $name does not close" >&2
  exit 1
}

start
screencapture -x "$screenshots/first-start.png" || true
first=$(place | cut -d, -f3)
# Wider than every app's smallest window (AppSpec.minimumWindowSize, rosebase's 920), and moved
# first: macOS cuts the size at the edge of the runner's screen, 1024 wide.
tell 'set position of window 1 to {60, 70}'
tell 'set size of window 1 to {960, 600}'
sleep 1
moved=$(place)
check 'the window moves' '60,70,960,600' "$moved"
stop

start
check 'the window opens where it was closed' "$moved" "$(place)"
screencapture -x "$screenshots/second-start.png" || true
tell 'set size of window 1 to {100, 100}'
smallest=$(place | cut -d, -f3)
check 'the window has a smallest size' yes "$([[ $smallest -ge 360 ]] && echo yes || echo "$smallest")"
check 'the first window is no smaller' yes "$([[ $first -ge $smallest ]] && echo yes || echo "$first")"
tell 'set position of window 1 to {60, 70}'
tell 'set size of window 1 to {960, 600}'
sleep 1
tell 'perform action "AXZoomWindow" of (first button of window 1 whose subrole is "AXFullScreenButton")' ||
  echo 'note: the window cannot be zoomed from a script here'
sleep 2
zoomed=$(place)
stop

start
check 'the window opens as large as it was left' "$zoomed" "$(place)"
screencapture -x "$screenshots/zoomed.png" || true
stop
rm -rf "$work"
