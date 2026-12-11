#!/usr/bin/env bash
# Starts the packages tool/package.sh made on clean distributions, in Docker: each must install
# with the dependencies it names and show its window (docs/development.md#linux-packages).
#
#   tool/package-test.sh <app> <out>    tests <out>.deb, <out>.AppImage and <out>.flatpak
set -euo pipefail

# The oldest distributions the packages promise to run on, and a current one.
readonly IMAGES=(debian:12 ubuntu:22.04 ubuntu:24.04)
# A Flatpak brings its own system: one distribution is enough.
readonly FLATPAK_IMAGE=ubuntu:24.04

if [[ ${1:-} != --inside ]]; then
  [[ $# -eq 2 ]] || { echo "usage: tool/package-test.sh <app> <out>" >&2; exit 2; }
  out=$(realpath "$2.deb")
  # run_in <image> <system | flatpak> [docker option]...
  run_in() {
    echo "== $1"
    docker run --rm "${@:3}" \
      -v "$(realpath "$0"):/package-test.sh:ro" \
      -v "$(dirname "$out"):/packages:ro" \
      "$1" /package-test.sh --inside "$app" "/packages/$(basename "$out" .deb)" "$2"
  }
  app=$1
  for image in "${IMAGES[@]}"; do run_in "$image" system; done
  # Flatpak makes a sandbox of its own, which a plain container may not.
  run_in "$FLATPAK_IMAGE" flatpak --privileged
  exit
fi

# Inside the container, as root.
app=$2
packages=$3
kind=$4

# Only a window already shown counts: the runner shows it with the first frame.
window_is_shown() {
  xdotool search --onlyvisible --class "dev.$app.$app" >/dev/null 2>&1
}

# Runs a command on a virtual screen until it shows a window of the app's class.
shows_window() {
  local name=$1 log=/tmp/$1.log
  shift
  # A session of its own, to end the app together with the bus it was started on: a window left
  # behind would pass for the next package's.
  setsid "$@" >"$log" 2>&1 &
  local pid=$!
  for _ in {1..60}; do
    if window_is_shown; then
      echo "   $name: the window is shown"
      kill -- "-$pid"
      wait "$pid" 2>/dev/null || true
      for _ in {1..20}; do
        window_is_shown || return 0
        sleep 0.5
      done
      echo "   $name: the window stays after the app was ended" >&2
      return 1
    fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.5
  done
  echo "   $name: no window" >&2
  cat "$log" >&2
  return 1
}

# A virtual screen for the windows.
start_screen() {
  apt-get install -y -qq --no-install-recommends xvfb xdotool dbus >/dev/null 2>&1
  Xvfb :99 -screen 0 1280x800x24 >/dev/null 2>&1 &
  export DISPLAY=:99
  until xdotool getdisplaygeometry >/dev/null 2>&1; do sleep 0.1; done
}

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq

if [[ $kind == flatpak ]]; then
  apt-get install -y -qq --no-install-recommends flatpak ca-certificates >/dev/null 2>&1
  start_screen
  # Flatpak asks the system bus about the installation.
  mkdir -p /run/dbus
  dbus-daemon --system --fork
  # The bundle names Flathub itself; it brings the runtime.
  flatpak install -y --noninteractive "$packages.flatpak" >/tmp/install.log 2>&1 ||
    { cat /tmp/install.log >&2; exit 1; }
  shows_window Flatpak dbus-run-session -- flatpak run "dev.$app.$app"
  exit
fi

# The package first and alone: the tools below must not bring what it fails to name.
apt-get install -y -qq --no-install-recommends "$packages.deb" >/dev/null 2>&1
if ldd "/usr/lib/$app/$app" "/usr/lib/$app/lib/libflutter_linux_gtk.so" | grep 'not found'; then
  exit 1
fi
start_screen

shows_window deb dbus-run-session -- "$app"
apt-get remove -y -qq "$app" >/dev/null 2>&1
[[ ! -e /usr/lib/$app ]] || { echo "   deb: files are left after removing it" >&2; exit 1; }

appimage=/tmp/$app.AppImage
cp "$packages.AppImage" "$appimage"
# A host such as NixOS may hand every AppImage to a launcher of its own (binfmt_misc), also in
# its containers, where that launcher is missing. Without the mark the kernel runs the file.
"$appimage" --appimage-version >/dev/null 2>&1 ||
  printf '\0\0\0' | dd of="$appimage" bs=1 seek=8 conv=notrunc status=none
# A container has no FUSE to mount the AppImage with.
APPIMAGE_EXTRACT_AND_RUN=1 shows_window AppImage dbus-run-session -- "$appimage"
