#!/usr/bin/env bash
# Packs an app's release bundle as a deb, an AppImage and a Flatpak
# (docs/development.md#linux-packages).
#
#   tool/package.sh <app> <version> <bundle> <out>    writes <out>.deb, .AppImage and .flatpak
#
# What differs between the apps is in apps/<app>/linux/packaging/: the deb's control file, the
# Flatpak's metadata, and the desktop entry and AppStream description, named after the runner's
# APPLICATION_ID, which ties the window to its icon.
set -euo pipefail

cd "$(dirname "$0")/.."

# The oldest glibc the packages run on: Debian 12 and Ubuntu 22.04 have a newer one.
readonly GLIBC=2.34

# What an AppImage starts with: it mounts the file system behind it and runs its AppRun.
readonly RUNTIME_URL=https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64
readonly RUNTIME_SHA256=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d

die() {
  echo "package: $*" >&2
  exit 1
}

[[ $# -eq 4 ]] || die "usage: tool/package.sh <app> <version> <bundle> <out>"
readonly APP=$1 VERSION=$2 BUNDLE=$3 OUT=$4
readonly PACKAGING=apps/$APP/linux/packaging
readonly WORK=build/package/$APP

[[ -d $PACKAGING ]] || die "$APP has no $PACKAGING"
[[ -x $BUNDLE/$APP ]] || die "no release bundle in $BUNDLE: run make dist first"
for tool in readelf dpkg-deb mksquashfs curl flatpak; do
  command -v "$tool" >/dev/null || die "$tool is missing"
done

entries=("$PACKAGING"/*.desktop)
[[ ${#entries[@]} -eq 1 && -f ${entries[0]} ]] || die "$PACKAGING must hold one desktop entry"
APP_ID=$(basename "${entries[0]}" .desktop)
readonly APP_ID

DATE=$(sed -n "s/^## \[$VERSION\] - //p" "apps/$APP/CHANGELOG.md")
readonly DATE
[[ -n $DATE ]] || die "apps/$APP/CHANGELOG.md has no release $VERSION"

# A bundle linked on NixOS or on a too new distribution packs well and does not start elsewhere.
check_bundle() {
  local file headers
  for file in "$BUNDLE/$APP" "$BUNDLE"/lib/*.so; do
    headers=$(readelf -ld "$file")
    if [[ $headers == */nix/store* ]]; then
      die "$file is linked against /nix/store: build the bundle on Ubuntu or Debian"
    fi
    check_glibc "$file"
  done
}

check_glibc() {
  local needed
  needed=$(readelf -V "$1" | grep -oE 'GLIBC_[0-9.]+' | sed 's/GLIBC_//' | sort -V | tail -1 || true)
  if [[ $(printf '%s\n' "$needed" "$GLIBC" | sort -V | tail -1) != "$GLIBC" ]]; then
    die "$1 needs glibc $needed, the packages promise $GLIBC"
  fi
}

# The files under a prefix, the same in every package.
install_tree() {
  local prefix=$1
  local stage=stable
  [[ $VERSION == *-* ]] && stage=development
  mkdir -p "$prefix/bin" "$prefix/lib" "$prefix/share/applications" "$prefix/share/metainfo" \
    "$prefix/share/icons/hicolor/256x256/apps"
  cp -r "$BUNDLE" "$prefix/lib/$APP"
  # The runner finds its data beside the file the link leads to.
  ln -s "../lib/$APP/$APP" "$prefix/bin/$APP"
  cp "$PACKAGING/$APP_ID.desktop" "$prefix/share/applications/"
  # Alphas and betas sort before the release with `~`, as in a deb.
  sed -e "s/@VERSION@/${VERSION/-/\~}/" -e "s/@DATE@/$DATE/" -e "s/@STAGE@/$stage/" \
    "$PACKAGING/$APP_ID.metainfo.xml" >"$prefix/share/metainfo/$APP_ID.metainfo.xml"
  cp "apps/$APP/assets/app_icon.png" "$prefix/share/icons/hicolor/256x256/apps/$APP_ID.png"
}

pack_deb() {
  local root=$WORK/deb size
  install_tree "$root/usr"
  mkdir -p "$root/usr/share/doc/$APP" "$root/DEBIAN"
  cp LICENSE "$root/usr/share/doc/$APP/copyright"
  chmod -R u=rwX,go=rX "$root"
  size=$(du -sk --apparent-size "$root/usr" | cut -f1)
  # `~` sorts before the end of the version: 0.5.0~alpha.1 is older than 0.5.0.
  sed -e "s/@VERSION@/${VERSION/-/\~}/" -e "s/@INSTALLED_SIZE@/$size/" -e "s/@GLIBC@/$GLIBC/" \
    "$PACKAGING/control" >"$root/DEBIAN/control"
  # xz: not every distribution's dpkg reads Ubuntu's default, zstd.
  dpkg-deb --root-owner-group -Zxz --build "$root" "$OUT.deb" >/dev/null
}

# GTK and the graphics drivers are the system's, as for the archive: a bundled GTK would miss
# the desktop's theme and input methods. libepoxy, which Flutter loads itself, is bundled: NixOS'
# appimage-run has GTK but not what GTK depends on.
pack_appimage() {
  local root=$WORK/AppDir runtime=build/package/runtime-${RUNTIME_SHA256::12}
  install_tree "$root/usr"
  local epoxy
  epoxy=$(ldconfig -p | sed -n 's/.*libepoxy\.so\.0 .*x86-64.* => //p' | head -1)
  [[ -n $epoxy ]] || die "libepoxy is missing"
  check_glibc "$epoxy"
  cp -L "$epoxy" "$root/usr/lib/$APP/lib/libepoxy.so.0"
  mkdir -p "$root/usr/share/doc/libepoxy0"
  cp /usr/share/doc/libepoxy0/copyright "$root/usr/share/doc/libepoxy0/"
  # A link, not a script: the app and what it starts get the user's environment unchanged.
  ln -s "usr/bin/$APP" "$root/AppRun"
  ln -s "usr/share/applications/$APP_ID.desktop" "$root/$APP_ID.desktop"
  cp "apps/$APP/assets/app_icon.png" "$root/$APP_ID.png"
  ln -s "$APP_ID.png" "$root/.DirIcon"
  chmod -R u=rwX,go=rX "$root"

  if [[ ! -f $runtime ]]; then
    curl -fsSL --retry 3 -o "$runtime.part" "$RUNTIME_URL"
    sha256sum --quiet -c <<<"$RUNTIME_SHA256  $runtime.part" || die "the AppImage runtime differs"
    mv "$runtime.part" "$runtime"
  fi
  mksquashfs "$root" "$WORK/squashfs" -all-root -noappend -comp zstd -quiet -no-progress
  cat "$runtime" "$WORK/squashfs" >"$OUT.AppImage"
  chmod 755 "$OUT.AppImage"
}

# A bundle file: it names Flathub, where Flatpak gets the runtime from when installing it.
pack_flatpak() {
  local root=$WORK/flatpak repo=$WORK/repo
  install_tree "$root/files"
  chmod -R u=rwX,go=rX "$root/files"
  cp "$PACKAGING/flatpak.ini" "$root/metadata"
  flatpak build-finish "$root" >/dev/null
  flatpak build-export "$repo" "$root" stable >/dev/null
  flatpak build-bundle --runtime-repo=https://flathub.org/repo/flathub.flatpakrepo \
    "$repo" "$OUT.flatpak" "$APP_ID" stable
}

check_bundle
rm -rf "$WORK"
mkdir -p "$WORK" "$(dirname "$OUT")"
pack_deb
pack_appimage
pack_flatpak
for file in "$OUT.deb" "$OUT.AppImage" "$OUT.flatpak"; do
  (cd "$(dirname "$file")" && sha256sum "$(basename "$file")" >"$(basename "$file").sha256")
done
