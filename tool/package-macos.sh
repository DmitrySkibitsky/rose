#!/usr/bin/env bash
# Packs an app's release bundle as a macOS disk image (docs/development.md#macos).
#
#   tool/package-macos.sh <app>    writes build/dist/<app>-<version>-macos.dmg and its SHA-256,
#                                  from the bundle of `flutter build macos`
set -euo pipefail
cd "$(dirname "$0")/.."

app=$1
version=$(sed -n 's/^version: *\([^+ ]*\).*$/\1/p' "apps/$app/pubspec.yaml")
[[ -n $version ]] || { echo "package-macos: no version in apps/$app/pubspec.yaml" >&2; exit 1; }
name=$app-$version-macos
bundle=$(echo "apps/$app/build/macos/Build/Products/Release/"*.app)
[[ -d $bundle ]] || { echo "package-macos: no bundle: $bundle" >&2; exit 1; }

# What the user drags the app to lies beside it.
image=$(mktemp -d)
trap 'rm -rf "$image"' EXIT
ditto "$bundle" "$image/$(basename "$bundle")"
ln -s /Applications "$image/Applications"

# Without a Developer ID the signature is ad hoc, but it must hold: an arm64 Mac starts no app
# whose signature is broken.
codesign --verify --deep --strict "$image"/*.app

mkdir -p build/dist
hdiutil create -quiet -ov -format UDZO -fs HFS+ -volname "$(basename "$bundle" .app)" -srcfolder "$image" \
  "build/dist/$name.dmg"
(cd build/dist && shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
echo "build/dist/$name.dmg"
